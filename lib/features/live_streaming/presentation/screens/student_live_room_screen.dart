import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/di/injection.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/live_streaming_cubit.dart';
import '../../data/models/live_session_model.dart';

class StudentLiveRoomScreen extends StatefulWidget {
  final String liveId;

  const StudentLiveRoomScreen({
    super.key,
    required this.liveId,
  });

  @override
  State<StudentLiveRoomScreen> createState() => _StudentLiveRoomScreenState();
}

class _StudentLiveRoomScreenState extends State<StudentLiveRoomScreen> {
  Room? _room;
  bool _isConnecting = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isHandRaised = false;
  bool _isMicEnabled = false;
  RemoteParticipant? _teacherParticipant;
  LiveSessionModel? _liveSession;
  StreamSubscription<LiveStreamingState>? _stateSub;
  bool _micGrantNotified = false;

  /// 'high' = 720p (أعلى طبقة المدرس بينشرها) / 'medium' = 480p /
  /// 'low' = 360p / 'auto' = أعلى جودة تناسب النت.
  ///
  /// الافتراضي 720p زي ما Kero طلب.
  String _qualityChoice = 'high';
  String? _myName;
  DateTime? _sessionStartedAt;
  bool _attendanceRecorded = false;
  int _creditedMinutes = 0;
  Timer? _attendanceTimer;

  /// قياس الجودة اللي الطالب بيستقبلها فعلاً (مش اللي اختارها بس).
  /// بنقرا من إحصائيات الـWebRTC المقاس اللي واصل والـfps والبيتريت،
  /// ونعرضهم في شيت الجودة — كده الاختيار قابل للتأكد بالعين والرقم.
  Timer? _statsTimer;
  final ValueNotifier<String> _statsLine =
      ValueNotifier<String>('بستنى الفيديو...');
  num? _prevBytes;
  num? _prevLost;
  num? _prevReceived;
  DateTime? _prevStatsAt;
  num _lastBitrate = 0;

  /// تدرّج «تلقائي»: بيبدأ من 720p وينزل لو النت بقى بيضيّع باكتات.
  VideoQuality _autoTarget = VideoQuality.HIGH;
  int _badSamples = 0;
  int _goodSamples = 0;

  /// اتعمل مرة واحدة لكل تغيير جودة: لو الـSFU مابعتش الطبقة المطلوبة
  /// بنعمل إعادة اشتراك واحدة تجبره يوزّع من جديد.
  bool _layerRetryDone = false;

  /// مستمع أحداث الغرفة. من غيره الطالب مابيعرفش ليه الاتصال اتقطع، فكان
  /// بيفضل على شاشة فيها كاميرا مقفولة لحد ما هو اللي يدوس مغادرة.
  EventsListener<RoomEvent>? _roomListener;

  /// الطالب خرج بنفسه (زرار مغادرة / زرار الرجوع) — مفيش رسالة ولا تصرّف.
  bool _leftRoom = false;

  /// اتصرّفنا مع نهاية البث مرة واحدة بس.
  bool _liveEndedHandled = false;

  /// المدرس اختفى من الغرفة (نت قطع / التطبيق اتقفل). بنستناه شوية يرجع
  /// قبل ما نطلّع الطالب، عشان قطعة نت لحظية ماتطردهوش من الحصة.
  Timer? _hostGoneTimer;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    final authState = getIt<AuthCubit>().state;
    if (authState is AuthAuthenticated) {
      _myName = authState.user.name;
    }
    _stateSub =
        context.read<LiveStreamingCubit>().stream.listen(_onLiveStateChanged);
    _initializeRoom();
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _attendanceTimer?.cancel();
    _statsTimer?.cancel();
    _hostGoneTimer?.cancel();
    _disconnectFromRoom();
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> _initializeRoom() async {
    try {
      setState(() {
        _isConnecting = true;
        _hasError = false;
      });

      // Get live session and token from Cubit
      final cubit = context.read<LiveStreamingCubit>();
      await cubit.getLiveSessionStream(widget.liveId);

      // Wait a bit for the state to update
      await Future.delayed(const Duration(milliseconds: 500));

      final state = cubit.state;
      _liveSession = state.currentLive;

      if (_liveSession == null) {
        throw Exception('البث غير موجود');
      }

      // البث خلص خلاص (المدرس أنهى وهو لسه بيدخل) — مفيش معنى للاتصال.
      if (_liveSession!.status == LiveStatus.ended) {
        throw Exception('البث ده خلص');
      }

      // Get token from Cloud Function
      final tokenData = await cubit.getLiveKitToken(
        roomName: _liveSession!.roomName,
        role: 'student',
      );

      if (tokenData == null || !tokenData.containsKey('token')) {
        // بنعرض رسالة السيرفر الحقيقية بدل الرسالة العامة، عشان الإيرور
        // يقول سببه بنفسه (permission-denied / not-found / failed-precondition).
        final detail = cubit.lastTokenError;
        throw Exception(
          detail == null || detail.trim().isEmpty
              ? 'تعذر الحصول على توكن البث'
              : 'تعذر الحصول على توكن البث\n$detail',
        );
      }

      final token = tokenData['token'] as String;
      // الدالة بترجّع wsUrl (وفي نسخ قديمة كانت url)
      final url = (tokenData['wsUrl'] ?? tokenData['url']) as String;

      // Connect to LiveKit room
      await _connectToRoom(url, token);
    } catch (e) {
      if (!mounted || _liveEndedHandled) return;
      setState(() {
        _isConnecting = false;
        _hasError = true;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _connectToRoom(String url, String token) async {
    if (!mounted || _liveEndedHandled) return;
    try {
      // adaptiveStream: false مقصود ومهم.
      // لما بيكون شغال، التطبيق بيبعت للـ SFU مقاس الفيديو اللي على الشاشة
      // (بالبكسل المنطقي، يعني أصغر من مقاس الشاشة الحقيقي)، والـ SFU بيسيب
      // اختيار الجودة اللي الطالب عمله وبيختار الطبقة من المقاس ده. النتيجة:
      // الطالب يختار 720p ويفضل واخد طبقة أقل — الجودة مش بتتغير خالص.
      // قافلينه عشان اختيار الطالب هو اللي يحدد الطبقة، والتقليل وقت ضعف النت
      // بيحصل برضه من الـ SFU (stream allocator) لوحده من غير adaptiveStream.
      // dynacast: true عشان المدرس ما يرفعش طبقة محدش بيشوفها.
      _room = Room(
        roomOptions: const RoomOptions(adaptiveStream: false, dynacast: true),
      );

      // بنسمع أحداث الغرفة من قبل الاتصال عشان مايفوتناش حاجة: المدرس خرج،
      // الغرفة اتقفلت من السيرفر، أو الطالب نفسه اتفصل.
      _roomListener = _room!.createListener()
        ..on<RoomDisconnectedEvent>(_onRoomDisconnected)
        ..on<ParticipantConnectedEvent>(_onParticipantConnected)
        ..on<ParticipantDisconnectedEvent>(_onParticipantDisconnected)
        // الصلاحية الحقيقية للمايك بتيجي من LiveKit (المدرس بيسحبها/يديها
        // على المشارك نفسه)، فلازم نسمعها عشان الزرار يتبع السيرفر.
        ..on<ParticipantPermissionsUpdatedEvent>(_onPermissionsUpdated)
        // الـ reconnect بيجيب صلاحيات جديدة من السيرفر، فبنقراها تاني.
        ..on<RoomReconnectedEvent>(_onRoomReconnected);

      await _room!.connect(url, token);

      // البث خلص وهو بيتصل (المدرس أنهى في اللحظة دي) — بنفصل على طول.
      if (!mounted || _liveEndedHandled) {
        await _disconnectFromRoom();
        return;
      }

      _room!.addListener(_onRoomUpdate);

      // بنسجّل اسم الطالب على المشارك عشان المدرس يشوفه في الغرفة
      final myName = _myName?.trim();
      if (myName != null && myName.isNotEmpty) {
        _room!.localParticipant?.setName(myName);
      }

      // بنسجّل الحضور من التطبيق نفسه — مش مستنيين webhook
      await _recordJoin();

      // بنمسك المدرس (اللي بينشر فيديو) — مش أي مشارك، عشان طالب فاتح المايك
      // مايتاخدش مكانه.
      _onRoomUpdate();

      // بعد الاتصال: الزرار يتبع الصلاحية اللي جت في التوكن، مش أي حالة قديمة.
      _syncMicWithPermission();

      setState(() {
        _isConnecting = false;
      });

      // بنقيس اللي واصل فعلاً كل ثانيتين (شوف _refreshReceivedStats).
      _startStatsMonitor();
    } catch (e) {
      if (!mounted || _liveEndedHandled) return;
      setState(() {
        _isConnecting = false;
        _hasError = true;
        _errorMessage = 'فشل الاتصال بالبث: ${e.toString()}';
      });
    }
  }

  // ==================== نهاية البث / خروج المدرس ====================

  /// مين المدرس في الغرفة؟ بنعرفه بالـ identity (توكن المدرس بيطلع بـ uid
  /// بتاعه)، ولو مش معروف بنعتمد على إنه هو اللي بينشر فيديو — الطلبة
  /// مابينشروش غير مايك.
  bool _isTeacher(RemoteParticipant participant) {
    final teacherId = _liveSession?.teacherId;
    if (teacherId != null &&
        teacherId.isNotEmpty &&
        participant.identity == teacherId) {
      return true;
    }
    return participant.videoTrackPublications.isNotEmpty;
  }

  void _onParticipantConnected(ParticipantConnectedEvent event) {
    if (!mounted || _leftRoom || _liveEndedHandled) return;
    // المدرس رجع بعد قطعة نت — بنلغي الطرد ونرجّع الفيديو.
    _hostGoneTimer?.cancel();
    _hostGoneTimer = null;
    if (_teacherParticipant == null && _isTeacher(event.participant)) {
      _setupParticipant(event.participant);
    }
  }

  void _onParticipantDisconnected(ParticipantDisconnectedEvent event) {
    if (!mounted || _leftRoom || _liveEndedHandled) return;

    final participant = event.participant;
    final wasTeacher = _teacherParticipant?.identity == participant.identity ||
        _isTeacher(participant);
    if (!wasTeacher) return;

    // بنشيل المشارك القديم عشان لو رجع تاني نمسك المشارك الجديد ونرجّع
    // الجودة المختارة عليه.
    if (_teacherParticipant?.identity == participant.identity) {
      setState(() => _teacherParticipant = null);
    }

    if (_liveSession?.status == LiveStatus.ended) {
      unawaited(_exitAfterLiveEnded('البث خلص — المدرس أنهى البث'));
      return;
    }

    _hostGoneTimer?.cancel();
    _hostGoneTimer = Timer(const Duration(seconds: 20), () {
      if (!mounted || _leftRoom || _liveEndedHandled) return;
      final teacher = _teacherParticipant;
      final stillGone = teacher == null ||
          !(_room?.remoteParticipants.containsKey(teacher.identity) ?? false);
      if (!stillGone) return;
      if (_liveSession?.status == LiveStatus.ended) {
        unawaited(_exitAfterLiveEnded('البث خلص — المدرس أنهى البث'));
        return;
      }
      unawaited(_exitAfterLiveEnded('المدرس خرج من البث'));
    });
  }

  void _onRoomDisconnected(RoomDisconnectedEvent event) {
    if (!mounted || _leftRoom || _liveEndedHandled) return;
    // إحنا اللي فصلنا — مفيش حاجة نعملها.
    if (event.reason == DisconnectReason.clientInitiated) return;

    if (_liveSession?.status == LiveStatus.ended) {
      unawaited(_exitAfterLiveEnded('البث خلص — المدرس أنهى البث'));
      return;
    }
    unawaited(_exitAfterLiveEnded('انقطع البث'));
  }

  /// بيطلّع الطالب من البث لوحده — كأنه داس «مغادرة» — ويرجّعه لصفحة
  /// اللايفات ومعاه رسالة توضح إيه اللي حصل. بيقفل الحضور الأول عشان
  /// الدقايق تتسجل صح.
  Future<void> _exitAfterLiveEnded(String message) async {
    if (!mounted || _liveEndedHandled || _leftRoom) return;
    _liveEndedHandled = true;
    _hostGoneTimer?.cancel();
    _hostGoneTimer = null;
    _statsTimer?.cancel();
    _attendanceTimer?.cancel();

    await _disconnectFromRoom();
    if (!mounted) return;
    // لو في شيت جودة أو dialog فاتح فوق شاشة البث، بنقفلهم الأول — من غير
    // كده الـpop هيقفل الشيت ويسيب الطالب في الغرفة على كاميرا مقفولة.
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    if (route != null && !route.isCurrent) {
      navigator.popUntil((r) => r == route);
    }
    navigator.pop(message);
  }

  void _setupParticipant(RemoteParticipant participant) {
    setState(() {
      _teacherParticipant = participant;
    });
    unawaited(_reapplySelectedQuality());

    participant.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _onRoomUpdate() {
    if (_room == null || !mounted) return;

    // Update teacher participant: بنفضّل اللي بينشر فيديو (هو المدرس)، عشان
    // مشارك تاني (طالب فاتح المايك) مايتاخدش مكانه.
    if (_teacherParticipant == null) {
      final remotes = _room!.remoteParticipants.values;
      final publishers =
          remotes.where((p) => p.videoTrackPublications.isNotEmpty);
      final pick = publishers.isNotEmpty
          ? publishers.first
          : (remotes.length == 1 ? remotes.first : null);
      if (pick != null) _setupParticipant(pick);
    }

    // المشاركة ممكن تتغيّر (كاميرا ← مشاركة شاشة، أو إعادة اتصال)، فبنطبّق
    // الجودة المختارة على اللي معروض دلوقتي.
    unawaited(_reapplySelectedQuality());
    _pauseUnusedVideoPublications();

    setState(() {});
  }

  DocumentReference<Map<String, dynamic>>? get _attendanceDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('lives')
        .doc(widget.liveId)
        .collection('attendance')
        .doc(uid);
  }

  /// أول دخول بيكتب joinedAt + أول join. الدخول التاني بيضيف join جديدة
  /// ويشيل leftAt. الدقايق بتتسجل أول بأول (كل دقيقة) عشان لو التطبيق
  /// اتقفل فجأة مايضيعش وقت الطالب، وبتتراكم في totalMinutes.
  Future<void> _recordJoin() async {
    final doc = _attendanceDoc;
    if (doc == null) return;

    _sessionStartedAt = DateTime.now();
    _creditedMinutes = 0;
    final name = _myName?.trim();
    // Firestore بيرفض serverTimestamp جوه array، فبنكتب Timestamp حقيقي.
    final nowTs = Timestamp.now();

    try {
      // المعاملة دي مهمة: لو التطبيق اتقفل والطالب رجع، ممنوع نكتب
      // totalMinutes = 0 ونمسح اللي اتجمع قبل كده. بنقرا ونكتب في نفس
      // اللحظة، والدخول الجديد بيفتح جلسة جديدة (lastJoinedAt) من غير ما
      // يلمس الدقايق القديمة.
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(doc);
        if (!snapshot.exists) {
          transaction.set(doc, {
            'joinedAt': FieldValue.serverTimestamp(),
            'lastJoinedAt': nowTs,
            'joins': [nowTs],
            'totalMinutes': 0,
            'sessionMinutes': 0,
            if (name != null && name.isNotEmpty) 'name': name,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.update(doc, {
            'lastJoinedAt': nowTs,
            'sessionMinutes': 0,
            'joins': FieldValue.arrayUnion([nowTs]),
            'leftAt': FieldValue.delete(),
            if (name != null && name.isNotEmpty) 'name': name,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
      _attendanceRecorded = true;
      _startAttendanceHeartbeat();
    } catch (e) {
      debugPrint('attendance join failed: $e');
    }
  }

  void _startAttendanceHeartbeat() {
    _attendanceTimer?.cancel();
    _attendanceTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _creditAttendanceMinutes();
    });
  }

  /// بتحسب الدقايق الكاملة اللي عدّت من أول الجلسة وتضيف الجديد بس.
  /// كل ما الطالب يقعد في الغرفة، الدقايق بتتكتب في Firestore على طول.
  Future<void> _creditAttendanceMinutes() async {
    final doc = _attendanceDoc;
    final started = _sessionStartedAt;
    if (doc == null || started == null || !_attendanceRecorded) return;

    final elapsed = DateTime.now().difference(started).inMinutes;
    final due = elapsed - _creditedMinutes;
    if (due <= 0) return;

    _creditedMinutes = elapsed;
    try {
      await doc.update({
        // totalMinutes = مجموع الجلسات المقفولة + الجلسة المفتوحة الحالية.
        // sessionMinutes = اللي اتسجل في الجلسة المفتوحة بس، عشان لو
        // السيرفر هو اللي قفل الجلسة (الطالب قطع فجأة) مايحسبش نفس الدقايق مرتين.
        'totalMinutes': FieldValue.increment(due),
        'sessionMinutes': FieldValue.increment(due),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // نرجّع العداد زي ما كان عشان نحاول تاني في الدقيقة اللي بعدها
      _creditedMinutes -= due;
      debugPrint('attendance heartbeat failed: $e');
    }
  }

  /// بتقفل الجلسة: بتسجل آخر دقايق ناقصة + وقت الخروج.
  Future<void> _recordLeave() async {
    if (!_attendanceRecorded) return;
    _attendanceTimer?.cancel();
    _attendanceTimer = null;

    await _creditAttendanceMinutes();
    _attendanceRecorded = false;

    final doc = _attendanceDoc;
    if (doc == null) return;
    try {
      await doc.update({
        'leftAt': FieldValue.serverTimestamp(),
        'sessionMinutes': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('attendance leave failed: $e');
    }
  }

  Future<void> _disconnectFromRoom() async {
    _leftRoom = true;
    await _recordLeave();
    _roomListener?.dispose();
    _roomListener = null;
    try {
      _room?.removeListener(_onRoomUpdate);
      await _room?.disconnect();
      _room?.dispose();
      _room = null;
    } catch (e) {
      debugPrint('Error disconnecting: $e');
    }
  }

  Future<void> _toggleHandRaise() async {
    final cubit = context.read<LiveStreamingCubit>();
    final next = !_isHandRaised;
    setState(() => _isHandRaised = next);

    try {
      if (next) {
        await cubit.raiseHand(widget.liveId, studentName: _myName);
      } else {
        await cubit.lowerHand(widget.liveId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next ? 'تم رفع اليد — المدرس هيشوفها' : 'تم خفض اليد'),
          backgroundColor: next ? Colors.orange : Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isHandRaised = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('مش قادر أرفع اليد: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  bool _hasMicPermission() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    final live = context.read<LiveStreamingCubit>().state.currentLive;
    return live?.micPermissions[uid] ?? false;
  }

  void _onLiveStateChanged(LiveStreamingState state) {
    final live = state.currentLive;
    if (live == null || !mounted) return;

    _liveSession = live;

    // المدرس داس «إنهاء البث» — بنطلّع الطالب لوحده بدل ما يقعد على كاميرا
    // مقفولة يستنى هو اللي يدوس مغادرة.
    if (live.status == LiveStatus.ended) {
      unawaited(_exitAfterLiveEnded('البث خلص — المدرس أنهى البث'));
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final raised = live.raisedHands.contains(uid);
    if (raised != _isHandRaised) {
      setState(() => _isHandRaised = raised);
    }

    // الفايرستور بيقول إن المدرس سحب المايك — بنقفل على طول،
    // والحقيقة النهائية من صلاحية LiveKit نفسها في _syncMicWithPermission.
    final hasMic = live.micPermissions[uid] ?? false;
    if (!hasMic) {
      _micGrantNotified = false;
      if (_isMicEnabled) {
        _isMicEnabled = false;
        _room?.localParticipant?.setMicrophoneEnabled(false).ignore();
      }
      setState(() {});
    }
    _syncMicWithPermission();
  }

  /// الصلاحية الحقيقية من LiveKit — دي المصدر، مش زرار التطبيق.
  ///
  /// الطالب بياخد canPublish: true من السيرفر في حالة واحدة بس: لما المدرس
  /// يفتحله المايك، والمصدر المسموح ليه هو المايك فقط. فالحقل ده هو الحقيقة
  /// اللي بنبني عليها الزرار، مش خريطة الفايرستور.
  bool _micPermissionHeld() {
    final permissions = _room?.localParticipant?.permissions;
    if (permissions == null) return false;
    return permissions.canPublish;
  }

  /// بيوحّد زرار المايك مع الصلاحية اللي السيرفر مديها فعليًا.
  /// بيتنادى بعد الاتصال، بعد أي تغيير في الصلاحيات، وبعد الـ reconnect.
  void _syncMicWithPermission() {
    if (!mounted) return;
    final allowed = _micPermissionHeld();

    if (!allowed) {
      final wasOn = _isMicEnabled;
      _isMicEnabled = false;
      _micGrantNotified = false;
      if (wasOn) {
        _room?.localParticipant?.setMicrophoneEnabled(false).ignore();
      }
      setState(() {});
      return;
    }

    // الصلاحية موجودة والمايك مقفول: المدرس فتحه، بنفتحه للطالب على طول.
    if (!_isMicEnabled && !_micGrantNotified && _hasMicPermission()) {
      _micGrantNotified = true;
      _enableMicAfterGrant();
      return;
    }

    setState(() {});
  }

  void _onPermissionsUpdated(ParticipantPermissionsUpdatedEvent event) {
    if (event.participant is! LocalParticipant) return;
    _syncMicWithPermission();
  }

  void _onRoomReconnected(RoomReconnectedEvent event) {
    _syncMicWithPermission();
  }

  /// المدرس منح المايك — بنفتحه فورًا عشان الطالب يتكلم من غير خطوة زيادة.
  Future<void> _enableMicAfterGrant() async {
    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) return;
    try {
      await localParticipant.setMicrophoneEnabled(true);
      if (!mounted) return;
      setState(() => _isMicEnabled = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المدرس فتحلك المايك — اتكلم'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المدرس فتحلك المايك — دوس على زرار المايك'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _toggleMic() async {
    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) return;

    // المايك مقفول من السيرفر: مش بنفتح أي حاجة، بنقوله يرفع إيده.
    if (!_micPermissionHeld()) {
      if (_isMicEnabled) {
        _isMicEnabled = false;
        setState(() {});
      }
      _showMicLockedMessage();
      return;
    }

    try {
      final enabled = !_isMicEnabled;
      await localParticipant.setMicrophoneEnabled(enabled);
      if (!mounted) return;
      setState(() {
        _isMicEnabled = enabled;
      });
    } catch (e) {
      if (!mounted) return;
      // ممكن السيرفر يرفض لو الصلاحية اتسحبت في نفس اللحظة.
      _syncMicWithPermission();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المايك مش متاح دلوقتي — ارفع إيدك واستنى المدرس'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showMicLockedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('المايك مقفول — ارفع إيدك واستنى المدرس يفتحهولك'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldPop = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('مغادرة البث'),
            content: const Text('هل تريد مغادرة البث المباشر؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('مغادرة'),
              ),
            ],
          ),
        );

        if (shouldPop == true && mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isConnecting) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'جاري الاتصال بالبث...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SelectableText(
                _errorMessage,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('العودة'),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        // Teacher's Video or Placeholder
        if (_teacherParticipant != null)
          _buildTeacherVideo()
        else
          const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.person_outline,
                  size: 100,
                  color: Colors.white38,
                ),
                SizedBox(height: 16),
                Text(
                  'في انتظار المدرس...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),

        // Top Bar
        _buildTopBar(),

        // Bottom Controls
        _buildBottomControls(),
      ],
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            IconButton(
              onPressed: () async {
                final shouldPop = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('مغادرة البث'),
                    content: const Text('هل تريد مغادرة البث المباشر؟'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('إلغاء'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('مغادرة'),
                      ),
                    ],
                  ),
                );
                if (shouldPop == true && mounted) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.arrow_back),
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _liveSession?.title ?? 'بث مباشر',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.circle,
                          color: Colors.white,
                          size: 8,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'مباشر',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Microphone Toggle
            // الزرار بيبان مقفول طول ما السيرفر مش مدّي صلاحية الصوت،
            // ودوسه بيقول للطالب يرفع إيده — مش بيفتح المايك.
            _ControlButton(
              icon: _isMicEnabled ? Icons.mic : Icons.mic_off,
              label: _micPermissionHeld() ? 'الميكروفون' : 'المايك مقفول',
              isActive: _isMicEnabled,
              isLocked: !_micPermissionHeld(),
              onPressed: _toggleMic,
            ),

            // Raise Hand
            _ControlButton(
              icon: _isHandRaised ? Icons.back_hand : Icons.back_hand_outlined,
              label: 'رفع اليد',
              isActive: _isHandRaised,
              activeColor: Colors.orange,
              onPressed: _toggleHandRaise,
            ),

            // Video quality
            _ControlButton(
              icon: Icons.high_quality_outlined,
              label: _qualityLabel,
              isActive: false,
              onPressed: _showQualitySheet,
            ),

            // Leave
            _ControlButton(
              icon: Icons.call_end,
              label: 'مغادرة',
              isActive: false,
              backgroundColor: Colors.red,
              onPressed: () async {
                final shouldLeave = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('مغادرة البث'),
                    content: const Text('هل تريد مغادرة البث المباشر؟'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('إلغاء'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('مغادرة'),
                      ),
                    ],
                  ),
                );
                if (shouldLeave == true && mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  /// بيرجّع الفيديو اللي بنعرضه: مشاركة الشاشة لو موجودة، وإلا الكاميرا.
  /// بنرجّع الـ publication نفسه عشان نقدر نتحكم في الجودة.
  RemoteTrackPublication? _preferredVideoPublication() {
    final participant = _teacherParticipant;
    if (participant == null) return null;

    for (final publication in participant.videoTrackPublications) {
      if (publication.source == TrackSource.screenShareVideo &&
          publication.track != null) {
        return publication;
      }
    }
    for (final publication in participant.videoTrackPublications) {
      if (publication.track != null) {
        return publication;
      }
    }
    return null;
  }

  RemoteVideoTrack? _pickPreferredTeacherVideo() {
    final track = _preferredVideoPublication()?.track;
    return track is RemoteVideoTrack ? track : null;
  }

  /// LiveKit عنده 3 مستويات: LOW = 360p، MEDIUM = 480p، HIGH = 720p
  /// (أعلى طبقة المدرس بينشرها). الاختيار بيتبعت للـ SFU كـ quality، وطول ما
  /// adaptiveStream مقفول مفيش حاجة بتلغيه، فاللي الطالب بيختاره هو اللي بيوصل.
  VideoQuality get _selectedQuality {
    switch (_qualityChoice) {
      case 'auto':
        return _autoTarget;
      case 'medium':
        return VideoQuality.MEDIUM;
      case 'low':
        return VideoQuality.LOW;
      default:
        return VideoQuality.HIGH;
    }
  }

  /// المقاس اللي المفروض يوصل للجودة دي — بنستخدمه للتأكد بس.
  int _expectedHeight(VideoQuality quality) {
    switch (quality) {
      case VideoQuality.LOW:
        return 360;
      case VideoQuality.MEDIUM:
        return 480;
      default:
        return 720;
    }
  }

  /// الـSDK بيرجع من غير ما يبعت حاجة لو المطلوب هو نفس الجودة الحالية،
  /// فبنبعت قيمة تانية لحظة ونرجّع المطلوبة — كده الـSFU بيستلم طلب جديد.
  Future<void> _resendQuality(
      RemoteTrackPublication publication, VideoQuality wanted) async {
    final other =
        wanted == VideoQuality.HIGH ? VideoQuality.MEDIUM : VideoQuality.HIGH;
    await publication.setVideoQuality(other);
    await Future.delayed(const Duration(milliseconds: 120));
    await publication.setVideoQuality(wanted);
  }

  Future<void> _applyVideoQuality(VideoQuality quality) async {
    final publication = _preferredVideoPublication();
    if (publication == null) return;
    _layerRetryDone = false;
    try {
      if (publication.videoQuality == quality) {
        await _resendQuality(publication, quality);
      } else {
        await publication.setVideoQuality(quality);
      }
      _verifyLayerSoon(quality);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('مش قادر أغيّر الجودة: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String get _qualityLabel {
    switch (_qualityChoice) {
      case 'auto':
        return 'تلقائي';
      case 'medium':
        return '480p';
      case 'low':
        return '360p';
      default:
        return '720p';
    }
  }

  /// بعد ما الطالب يختار جودة، بنشوف بعد 3 ثواني اللي وصل فعلاً. لو الـSFU
  /// بعت طبقة أقل من المطلوبة (ده اللي بيخلي التبديل مايعملش حاجة)، بنعمل
  /// «خبطة» للاشتراك مرة واحدة تجبره يوزّع الطبقة من جديد.
  void _verifyLayerSoon(VideoQuality quality) {
    if (_qualityChoice == 'auto') return;
    Timer(const Duration(seconds: 3), () async {
      if (!mounted) return;
      if (_selectedQuality != quality) return; // الطالب غيّر رأيه
      if (_layerRetryDone) return;
      final publication = _preferredVideoPublication();
      final track = publication?.track;
      if (publication == null || track is! RemoteVideoTrack) return;
      final stats = await track.getReceiverStats();
      final height = (stats?.frameHeight ?? 0).toInt();
      final expected = _expectedHeight(quality);
      if (height <= 0 || height >= expected * 0.8) return;
      _layerRetryDone = true;
      await _kickLayer(publication, quality);
    });
  }

  /// بنقفل الفيديو لحظة ونرجّعه: الاشتراك والتراك بيفضلوا زي ما هم، والـSFU
  /// بيعيد توزيع الطبقة. آمن أكتر من إلغاء الاشتراك وإعادته (ده ممكن يقطع
  /// الفيديو لو الـSFU اتأخر).
  Future<void> _kickLayer(
      RemoteTrackPublication publication, VideoQuality wanted) async {
    try {
      await publication.disable();
      await Future.delayed(const Duration(milliseconds: 250));
      await publication.enable();
      await _resendQuality(publication, wanted);
    } catch (e) {
      debugPrint('layer kick failed: $e');
    }
  }

  /// بنوقف أي فيديو من المدرس مش معروض على الشاشة دلوقتي (زي الكاميرا وهو
  /// شاير الشاشة): كان بيوصل للطالب ويتحمّل نت وبطارية على الفاضي، والـ SFU
  /// كمان بيبعتله باكتات محدش شايفها.
  void _pauseUnusedVideoPublications() {
    final participant = _teacherParticipant;
    if (participant == null) return;
    final preferred = _preferredVideoPublication();
    if (preferred == null) return;
    for (final publication in participant.videoTrackPublications) {
      final isPreferred = publication.sid == preferred.sid;
      if (isPreferred) {
        if (!publication.enabled) unawaited(publication.enable());
      } else {
        if (publication.enabled) unawaited(publication.disable());
      }
    }
  }

  /// لو الطالب اختار جودة قبل ما فيديو المدرس يوصل، أو بعد إعادة اتصال، أو لما
  /// المدرس يتحوّل من الكاميرا لمشاركة الشاشة، بنعيد نطبّق اختياره على المشاركة
  /// الجديدة. من غير كده الاختيار يفضل مجرد شكل في الواجهة.
  Future<void> _reapplySelectedQuality() async {
    final publication = _preferredVideoPublication();
    if (publication == null) return;
    final wanted = _selectedQuality;
    if (publication.videoQuality == wanted) return;
    try {
      await publication.setVideoQuality(wanted);
    } catch (_) {
      // مش مشكلة: الطالب يقدر يختار تاني من القايمة.
    }
  }

  Future<void> _chooseQuality(String choice) async {
    setState(() {
      _qualityChoice = choice;
      if (choice == 'auto') _autoTarget = VideoQuality.HIGH;
    });
    _badSamples = 0;
    _goodSamples = 0;
    await _applyVideoQuality(_selectedQuality);
  }

  void _startStatsMonitor() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_refreshReceivedStats());
    });
    unawaited(_refreshReceivedStats());
  }

  /// بيقرا من إحصائيات الـWebRTC اللي واصل فعلاً: المقاس، الفريمات، البيتريت،
  /// ونسبة الباكتات الضايعة. ده اللي بيغذّي السطر اللي فوق خيارات الجودة،
  /// وهو كمان اللي بيحرّك «تلقائي».
  Future<void> _refreshReceivedStats() async {
    if (!mounted) return;
    final track = _pickPreferredTeacherVideo();
    if (track == null) {
      _statsLine.value = 'مفيش فيديو واصل دلوقتي';
      return;
    }

    final stats = await track.getReceiverStats();
    if (stats == null || !mounted) return;

    final now = DateTime.now();
    final bytes = stats.bytesReceived ?? 0;
    final elapsedMs =
        _prevStatsAt == null ? 0 : now.difference(_prevStatsAt!).inMilliseconds;
    if (_prevBytes != null && elapsedMs > 0) {
      final delta = bytes - _prevBytes!;
      if (delta >= 0) {
        _lastBitrate = (delta * 8 * 1000) / elapsedMs;
      }
    }

    final height = (stats.frameHeight ?? 0).toInt();
    final fps = (stats.framesPerSecond ?? 0).round();
    final mbps = (_lastBitrate / 1000000).toStringAsFixed(2);
    _statsLine.value =
        height > 0 ? '${height}p · $fps فريم · $mbps ميجا' : 'بستنى الفيديو...';

    // «تلقائي»: بينزل طبقة لو النت بقى بيضيّع باكتات، ويرجع يرفع لما يصفى.
    if (_qualityChoice == 'auto') {
      final lost = stats.packetsLost ?? 0;
      final received = stats.packetsReceived ?? 0;
      final lostDelta = _prevLost == null ? 0 : lost - _prevLost!;
      final recvDelta = _prevReceived == null ? 0 : received - _prevReceived!;
      final total = lostDelta + recvDelta;
      if (total > 20) {
        final lossRatio = lostDelta / total;
        if (lossRatio > 0.05) {
          _badSamples++;
          _goodSamples = 0;
        } else if (lossRatio < 0.01) {
          _goodSamples++;
          _badSamples = 0;
        }
      }
      if (_badSamples >= 2 && _autoTarget != VideoQuality.LOW) {
        _autoTarget = _autoTarget == VideoQuality.HIGH
            ? VideoQuality.MEDIUM
            : VideoQuality.LOW;
        _badSamples = 0;
        _goodSamples = 0;
        await _applyVideoQuality(_autoTarget);
      } else if (_goodSamples >= 5 && _autoTarget != VideoQuality.HIGH) {
        _autoTarget = _autoTarget == VideoQuality.LOW
            ? VideoQuality.MEDIUM
            : VideoQuality.HIGH;
        _badSamples = 0;
        _goodSamples = 0;
        await _applyVideoQuality(_autoTarget);
      }
    }

    _prevBytes = bytes;
    _prevLost = stats.packetsLost ?? 0;
    _prevReceived = stats.packetsReceived ?? 0;
    _prevStatsAt = now;
  }

  void _showQualitySheet() {
    // بنحدّث السطر اللي بيقول واصل إيه فعلاً أول ما الشيت يفتح.
    unawaited(_refreshReceivedStats());
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151B23),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 12,
          bottom: MediaQuery.of(context).padding.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'جودة الفيديو',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '720p هي أعلى جودة المدرس بيبعتها، و360p أخف على النت',
                style: TextStyle(color: Colors.white38, fontSize: 11.5),
              ),
              const SizedBox(height: 10),
              // المقاس اللي واصل فعلاً — مش الاختيار اللي مكتوب بس.
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1620),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ValueListenableBuilder<String>(
                  valueListenable: _statsLine,
                  builder: (_, line, __) => Text(
                    'واصل دلوقتي: $line',
                    style: const TextStyle(
                      color: Color(0xFF7FD1DE),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _QualityTile(
                label: 'تلقائي',
                subtitle: 'أعلى جودة تناسب النت — بتقل لو النت ضعف',
                selected: _qualityChoice == 'auto',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _chooseQuality('auto');
                },
              ),
              _QualityTile(
                label: '720p — أعلى جودة',
                subtitle: 'أوضح قراية للورق والكتابة',
                selected: _qualityChoice == 'high',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _chooseQuality('high');
                },
              ),
              _QualityTile(
                label: '360p',
                subtitle: 'أخف على النت — لو الصورة بتقطّع',
                selected: _qualityChoice == 'low',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _chooseQuality('low');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeacherVideo() {
    if (_teacherParticipant == null) {
      return const Center(
        child: Text(
          'لا يوجد مشاركين',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    final videoTrack = _pickPreferredTeacherVideo();

    if (videoTrack == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_off,
              size: 100,
              color: Colors.white38,
            ),
            SizedBox(height: 16),
            Text(
              'الكاميرا مغلقة',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox.expand(
      child: VideoTrackRenderer(videoTrack as VideoTrack),
    );
  }
}

class _QualityTile extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _QualityTile({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFF1E3A4A) : const Color(0xFF1E2836),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? const Color(0xFF4BA5B3) : Colors.white38,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color? activeColor;
  final Color? backgroundColor;
  final bool isLocked;
  final VoidCallback onPressed;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.isActive,
    this.activeColor,
    this.backgroundColor,
    this.isLocked = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ??
        (isActive
            ? (activeColor ?? Colors.blue)
            : Colors.white.withValues(alpha: isLocked ? 0.12 : 0.3));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: effectiveBackgroundColor,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    color: Colors.white.withValues(alpha: isLocked ? 0.45 : 1),
                    size: 28,
                  ),
                  if (isLocked)
                    Positioned(
                      right: -6,
                      bottom: -4,
                      child: Icon(
                        Icons.lock,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
