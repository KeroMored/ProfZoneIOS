import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/live_session_model.dart';
import '../cubit/live_streaming_cubit.dart';
import 'live_attendance_screen.dart';

/// غرفة البث بتاعة المدرس.
///
/// ملاحظة مهمة عن مشاركة الشاشة على الأندرويد:
/// من أندرويد 14 لازم يكون فيه Foreground Service شغال بنوع
/// `mediaProjection` قبل ما النظام يسمح بعمل MediaProjection، وإلا
/// التطبيق بيتقفل فورًا. عشان كده بنشغّل الخدمة (ScreenCaptureService)
/// من الـ MethodChannel قبل ما نطلب من LiveKit يبدأ المشاركة.
class TeacherLiveRoomScreen extends StatefulWidget {
  final LiveSessionModel liveSession;

  const TeacherLiveRoomScreen({super.key, required this.liveSession});

  @override
  State<TeacherLiveRoomScreen> createState() => _TeacherLiveRoomScreenState();
}

class _TeacherLiveRoomScreenState extends State<TeacherLiveRoomScreen> {
  static const MethodChannel _captureChannel =
      MethodChannel('com.mored.profzone/screen_capture');

  /// الكاميرا نفسها: 1280x720 بـ15 فريم. الـ params دي هي اللي بتتبعت
  /// للكاميرا كـ constraints (width / height / frameRate) — يعني ده مقاس
  /// التصوير الفعلي مش بس اللي بيتبعت.
  ///
  /// 15 فريم كفاية لورقة/سبورة، وبتوفر بيتات للوضوح بدل الحركة. الرفع عند
  /// المدرس 1.5 ميجا، فأي إعداد بيعدّي الرقم ده بيطابور ويبقى لاج + صورة
  /// وحشة، لأن الإنكودر بيقلل الجودة عشان يوصل لبيتريت مش موجود.
  ///
  /// ملاحظة عن الفوكس والإكسبوجر: الستاك اللي تحت (WebRTC Camera2Session)
  /// بيشغّل الفوكس التلقائي المستمر (CONTROL_AF_MODE_CONTINUOUS_VIDEO) و
  /// الإكسبوجر التلقائي (CONTROL_AE_MODE_ON) على طول، ومفيش في flutter_webrtc
  /// أي API للفوكس باللمس — الفوكس باللمس محتاج شغل نيتف جوه كاميرا الـ WebRTC.
  static const CameraCaptureOptions _cameraOptions = CameraCaptureOptions(
    cameraPosition: CameraPosition.back,
    maxFrameRate: 15,
    params: VideoParameters(
      dimensions: VideoDimensions(1280, 720),
      encoding: VideoEncoding(maxBitrate: 1000 * 1000, maxFramerate: 15),
    ),
  );

  /// simulcast: طبقتين بس — 720p للطالب اللي نته كويس و360p للي نته ضعيف.
  ///
  /// سقف الرفع = 1.0 + 0.25 = 1.25 ميجا + الصوت ≈ 1.3 ميجا، يعني تحت
  /// 1.5 ميجا (رفع المدرس) بهامش. الطبقة التالتة القديمة (480p) اتشالت لأن
  /// مجموع الطبقات كان بيعدّي الرفع، وده اللي كان بيعمل طابور وتأخير 3 ثواني
  /// وصورة مش واضحة في نفس الوقت.
  ///
  /// dynacast بيقفل أي طبقة محدش بيشوفها، فاللي بيتدفع فعلاً عادةً طبقة واحدة.
  static const VideoPublishOptions _publishOptions = VideoPublishOptions(
    simulcast: true,
    videoEncoding: VideoEncoding(maxBitrate: 1000 * 1000, maxFramerate: 15),
    // لو النت ضعف: نخسر فريمات مش دقة. maintainFramerate كان بيحافظ على
    // الفريمات ويبوّظ الوضوح، فالكتابة على الورق تبقى مش مقروءة.
    degradationPreference: DegradationPreference.maintainResolution,
    // مشاركة الشاشة: نص المستند محتاج بيتات، و1.5 ميجا كانت بتعدّي الرفع
    // فبقت 1.0 ميجا / 10 فريم — النص الثابت مش محتاج فريمات كتير.
    screenShareEncoding:
        VideoEncoding(maxBitrate: 1000 * 1000, maxFramerate: 10),
    // طبقة واحدة تحت الـ720p
    videoSimulcastLayers: [
      VideoParameters(
        dimensions: VideoDimensions(640, 360),
        encoding: VideoEncoding(maxBitrate: 250 * 1000, maxFramerate: 15),
      ),
    ],
  );

  /// الصوت: 24kbps للكلام + DTX (مش بيبعت وقت السكوت) + RED
  /// (بيمنع القطع لو باكت صوت ضاع).
  static const AudioPublishOptions _audioPublishOptions = AudioPublishOptions(
    audioBitrate: AudioPreset.speech,
    dtx: true,
    red: true,
  );

  Room? _room;
  EventsListener<RoomEvent>? _listener;

  bool _isConnecting = true;
  bool _isMicOn = false;
  bool _isCameraOn = false;
  bool _isScreenSharing = false;
  bool _isStartingShare = false;

  /// بنقفل الكاميرا وقت مشاركة الشاشة (الطالب مش شايفها أصلاً) ونرجّعها بعدها.
  bool _cameraPausedForShare = false;
  String? _connectionError;

  /// ساعة بتتحرك كل ثانية — الواجهة والمنيو بيقروا منها.
  final ValueNotifier<DateTime> _clock =
      ValueNotifier<DateTime>(DateTime.now());

  /// سطر بيقول المدرس بيصدر إيه فعلاً: كام طبقة بتتبعت، مقاس الطبقة العالية،
  /// الفريمات، البيتريت، وسبب تحديد الجودة لو الإنكودر مضغوط.
  /// ده اللي بيوضّح إن كان النت هو اللي قافل الجودة ولا حاجة في التطبيق.
  final ValueNotifier<String> _senderStats = ValueNotifier<String>('');
  Timer? _senderStatsTimer;
  num? _prevBytesSent;
  DateTime? _prevSenderStatsAt;
  Timer? _ticker;
  DateTime? _liveStartedAt;
  DateTime _openedAt = DateTime.now();

  final Map<String, String> _studentNames = {};

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _openedAt = DateTime.now();
    _liveStartedAt = widget.liveSession.startedAt;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _clock.value = DateTime.now();
    });

    // كل 5 ثواني: بنقرا إحصائيات الإرسال الفعلية للكاميرا.
    _senderStatsTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _readSenderStats());
    _readSenderStats();
    context.read<LiveStreamingCubit>().loadLiveSession(widget.liveSession.id);
    _connectToRoom();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _senderStatsTimer?.cancel();
    _clock.dispose();
    _senderStats.dispose();
    _stopCaptureService();
    _disconnectRoom();
    WakelockPlus.disable();
    super.dispose();
  }

  /// فصل المدرس عن الغرفة بس. البث نفسه بيفضل شغال والطلبة زي ما هما.
  Future<void> _disconnectRoom() async {
    _listener?.dispose();
    _listener = null;
    final room = _room;
    _room = null;
    if (room == null) return;
    try {
      await room.disconnect();
    } catch (e) {
      debugPrint('room disconnect failed: $e');
    }
    try {
      room.dispose();
    } catch (e) {
      debugPrint('room dispose failed: $e');
    }
  }

  /// الخروج من صفحة البث من غير إنهاء البث — بيرجع للشاشة اللي قبلها.
  Future<void> _leaveRoom() async {
    if (_isScreenSharing) {
      await _stopScreenShare();
    }
    await _disconnectRoom();
    if (!mounted) return;
    Navigator.pop(context);
  }

  // ==================== الاتصال ====================

  Future<void> _connectToRoom() async {
    try {
      final cubit = context.read<LiveStreamingCubit>();
      final tokenData = await cubit.getLiveKitToken(
        roomName: widget.liveSession.roomName,
        role: 'teacher',
      );

      if (tokenData == null) {
        final detail = cubit.lastTokenError;
        throw Exception(
          detail == null || detail.trim().isEmpty
              ? 'مش قادر أجيب تصريح الدخول للبث'
              : 'مش قادر أجيب تصريح الدخول للبث\n$detail',
        );
      }

      final wsUrl = (tokenData['wsUrl'] ?? tokenData['url']) as String?;
      final token = tokenData['token'] as String?;
      if (wsUrl == null || token == null) {
        throw Exception('بيانات الاتصال بالبث ناقصة');
      }

      final room = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
          defaultCameraCaptureOptions: _cameraOptions,
          defaultVideoPublishOptions: _publishOptions,
          defaultAudioPublishOptions: _audioPublishOptions,
        ),
      );
      _room = room;
      _listener = room.createListener();

      _listener!
        ..on<RoomConnectedEvent>((_) {})
        ..on<RoomDisconnectedEvent>((event) {
          if (!mounted) return;
          _isScreenSharing = false;
          _stopCaptureService();
          setState(() {});
        })
        ..on<ParticipantConnectedEvent>((event) {
          if (mounted) setState(() {});
        })
        ..on<ParticipantDisconnectedEvent>((event) {
          if (mounted) setState(() {});
        })
        ..on<LocalTrackUnpublishedEvent>((event) {
          if (event.publication.source == TrackSource.screenShareVideo) {
            _stopCaptureService();
            if (mounted) {
              setState(() => _isScreenSharing = false);
            }
          }
        });

      await room.connect(wsUrl, token);

      final localParticipant = room.localParticipant;
      if (localParticipant != null) {
        await localParticipant.setCameraEnabled(
          true,
          cameraCaptureOptions: _cameraOptions,
        );
        await localParticipant.setMicrophoneEnabled(true);
      }

      if (!mounted) return;
      setState(() {
        _isConnecting = false;
        _isCameraOn = true;
        _isMicOn = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isConnecting = false;
        _connectionError = _friendlyError(e);
      });
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('permission-denied')) {
      return 'مش مسموح لك تدخل البث ده';
    }
    if (text.contains('not-found')) {
      return 'البث مش موجود';
    }
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup')) {
      return 'مفيش اتصال بالإنترنت';
    }
    return text.replaceFirst('Exception: ', '');
  }

  // ==================== المايك والكاميرا ====================

  Future<void> _toggleMic() async {
    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) return;
    final next = !_isMicOn;
    setState(() => _isMicOn = next);
    try {
      await localParticipant.setMicrophoneEnabled(next);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isMicOn = !next);
      _snack('مش قادر أفتح المايك: ${_friendlyError(e)}', isError: true);
    }
  }

  Future<void> _toggleCamera() async {
    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) return;
    // لو المدرس بيفتح/يقفل الكاميرا بإيده، مبنرجّعهاش لوحده بعد المشاركة.
    _cameraPausedForShare = false;
    final next = !_isCameraOn;
    setState(() => _isCameraOn = next);
    try {
      await localParticipant.setCameraEnabled(
        next,
        cameraCaptureOptions: _cameraOptions,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCameraOn = !next);
      _snack('مش قادر أشغّل الكاميرا: ${_friendlyError(e)}', isError: true);
    }
  }

  Future<void> _switchCamera() async {
    final publication = _room?.localParticipant
        ?.getTrackPublicationBySource(TrackSource.camera);
    final track = publication?.track;
    if (track is! LocalVideoTrack) return;
    final options = track.currentOptions;
    final next = options is CameraCaptureOptions &&
            options.cameraPosition == CameraPosition.front
        ? CameraPosition.back
        : CameraPosition.front;
    await track.setCameraPosition(next);
  }

  // ==================== مشاركة الشاشة ====================

  Future<void> _startCaptureService() async {
    if (kIsWeb) return;
    try {
      await _captureChannel.invokeMethod<bool>('startScreenCaptureService');
    } on MissingPluginException {
      // المنصة مش أندرويد — مفيش خدمة نتشغلها.
    } catch (e) {
      debugPrint('screen capture service start failed: $e');
    }
  }

  Future<void> _stopCaptureService() async {
    if (kIsWeb) return;
    try {
      await _captureChannel.invokeMethod<bool>('stopScreenCaptureService');
    } on MissingPluginException {
      // ignore
    } catch (e) {
      debugPrint('screen capture service stop failed: $e');
    }
  }

  Future<void> _toggleScreenShare() async {
    if (_isStartingShare) return;

    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) {
      _snack('البث لسه بيتوصل، استنى لحظة');
      return;
    }

    if (_isScreenSharing) {
      await _stopScreenShare();
      return;
    }

    setState(() => _isStartingShare = true);
    try {
      // الخدمة لازم تكون شغالة قبل طلب الـ MediaProjection (أندرويد بس).
      await _startCaptureService();

      // على الآيفون المشاركة بتم عن طريق Broadcast Upload Extension،
      // ومعرّف الإكستنشن والـ App Group متسجلين في ios/Runner/Info.plist
      // (RTCScreenSharingExtension و RTCAppGroupIdentifier).
      await localParticipant.setScreenShareEnabled(
        true,
        screenShareCaptureOptions: ScreenShareCaptureOptions(
          useiOSBroadcastExtension: true,
          // 1080p بـ12 فريم: المستندات مش محتاجة فريمات كتير، والبيتات
          // بتروح للنص عشان يبقى مقروء (الـbitrate نفسه في _publishOptions).
          params: VideoParameters(
            dimensions: VideoDimensions(1920, 1080),
            encoding: VideoEncoding(maxBitrate: 1500 * 1000, maxFramerate: 12),
          ),
        ),
      );

      // الكاميرا مش معروضة للطلبة وقت المشاركة، فبنقفلها: ده بيوفّر
      // ~1 ميجا من الرفع وبيقلل حمل الإنكودر، يعني المشاركة نفسها تبقى أسلس.
      if (_isCameraOn) {
        _cameraPausedForShare = true;
        try {
          await localParticipant.setCameraEnabled(false);
        } catch (e) {
          debugPrint('pause camera for share failed: $e');
        }
      }

      if (!mounted) return;
      setState(() {
        _isScreenSharing = true;
        _isStartingShare = false;
        if (_cameraPausedForShare) _isCameraOn = false;
      });
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        _snack(
          'افتح مركز التحكم، اضغط مطوّل على زرار التسجيل، اختار ProfZone، وبعدها «بدء البث»',
        );
      } else {
        _snack('الشاشة بتتشير — افتح الـ PDF من برّه التطبيق وهيتشير معاك');
      }
    } catch (e) {
      await _stopCaptureService();
      if (!mounted) return;
      setState(() => _isStartingShare = false);
      _showShareError(e);
    }
  }

  Future<void> _stopScreenShare() async {
    try {
      await _room?.localParticipant?.setScreenShareEnabled(false);
    } catch (e) {
      debugPrint('stop screen share failed: $e');
    }
    await _stopCaptureService();

    if (_cameraPausedForShare) {
      _cameraPausedForShare = false;
      try {
        await _room?.localParticipant?.setCameraEnabled(
          true,
          cameraCaptureOptions: _cameraOptions,
        );
        if (mounted) setState(() => _isCameraOn = true);
      } catch (e) {
        debugPrint('resume camera after share failed: $e');
      }
    }

    if (!mounted) return;
    setState(() => _isScreenSharing = false);
  }

  void _showShareError(Object error) {
    final text = error.toString();
    final isCancel = text.toLowerCase().contains('cancel') ||
        text.contains('didn\'t give permission') ||
        text.contains('Permission denied');

    if (isCancel) {
      _snack('اتلغت مشاركة الشاشة');
      return;
    }

    final isIos = defaultTargetPlatform == TargetPlatform.iOS;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مشاركة الشاشة ما اشتغلتش'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isIos
                    ? 'التطبيق مش لاقي الـ Broadcast Extension. اتأكد إن الإكستنشن مضاف في Xcode بنفس الـ bundle id: com.mored.profzone.BroadcastExtension، والـ App Group: group.com.mored.profzone. وابعت الرسالة دي:'
                    : 'النظام رفض بدء المشاركة. ابعت الرسالة اللي تحت دي عشان نعرف السبب بالظبط:',
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  text,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }

  // ==================== الواجهة ====================

  @override
  Widget build(BuildContext context) {
    // زرار الرجوع في الأندرويد بيخرج من الصفحة بس (dispose بيفصل الغرفة)،
    // مش بينهي البث. إنهاء البث مكانه الوحيد: آخر بند في المنيو.
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      body: BlocListener<LiveStreamingCubit, LiveStreamingState>(
        listenWhen: (previous, current) =>
            previous.currentLive?.startedAt != current.currentLive?.startedAt,
        listener: (context, state) {
          final startedAt = state.currentLive?.startedAt;
          if (startedAt != null && startedAt != _liveStartedAt) {
            setState(() => _liveStartedAt = startedAt);
          }
        },
        child: _isConnecting
            ? _buildConnecting()
            : (_connectionError != null
                ? _buildConnectionError()
                : _buildRoom()),
      ),
    );
  }

  Widget _buildConnecting() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 18),
          Text(
            'جاري الاتصال بالبث...',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white38, size: 64),
            const SizedBox(height: 16),
            Text(
              _connectionError ?? 'فشل الاتصال',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  child: const Text('رجوع'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isConnecting = true;
                      _connectionError = null;
                    });
                    _connectToRoom();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('حاول تاني'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoom() {
    final previewTrack = _previewTrack();

    return Stack(
      fit: StackFit.expand,
      children: [
        // الفيديو
        if (previewTrack != null)
          Positioned.fill(child: VideoTrackRenderer(previewTrack))
        else
          Positioned.fill(child: _buildNoVideo()),

        // لمسة علوية وسفلية
        _buildTopScrim(),
        _buildBottomScrim(),

        // شريط المشاركة
        if (_isScreenSharing) _buildSharingBanner(),
      ],
    );
  }

  VideoTrack? _previewTrack() {
    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) return null;
    final source =
        _isScreenSharing ? TrackSource.screenShareVideo : TrackSource.camera;
    final publication = localParticipant.getTrackPublicationBySource(source);
    final track = publication?.track;
    if (track is LocalVideoTrack) return track;
    return null;
  }

  Widget _buildNoVideo() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.videocam_off_rounded,
              color: Colors.white24, size: 72),
          const SizedBox(height: 12),
          Text(
            _isCameraOn ? 'جاري تشغيل الكاميرا...' : 'الكاميرا مقفولة',
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildTopScrim() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          left: 14,
          right: 14,
          bottom: 22,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xCC000000), Color(0x00000000)],
          ),
        ),
        child: Row(
          children: [
            // شارة البث + المدة
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'مباشر',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: context.sp(12),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<DateTime>(
              valueListenable: _clock,
              builder: (context, now, _) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_outlined,
                        color: Colors.white, size: 14),
                    const SizedBox(width: 5),
                    Text(
                      _formatDuration(now.difference(_startAnchor)),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.sp(12),
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            // اللي بيتبعت فعلاً من الكاميرا (طبقات/مقاس/بيتريت/سبب التحديد)
            ValueListenableBuilder<String>(
              valueListenable: _senderStats,
              builder: (context, line, _) {
                if (line.isEmpty) return const SizedBox();
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      line,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: context.sp(10.5),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
            // عدد المشاهدين — بالضغط بيفتح الحضور
            GestureDetector(
              onTap: _openAttendance,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.remove_red_eye_outlined,
                        color: Colors.white, size: 14),
                    const SizedBox(width: 5),
                    Text(
                      '${_room?.remoteParticipants.length ?? 0}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.sp(12),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            _CircleIconButton(
              icon: Icons.close_rounded,
              tooltip: 'خروج من البث',
              onTap: _leaveRoom,
            ),
          ],
        ),
      ),
    );
  }

  /// بيقرا من إحصائيات الإرسال بتاعة الكاميرا: عدد الطبقات اللي فعلاً
  /// بتتبعت (simulcast)، مقاس الطبقة العالية، الفريمات، البيتريت، وسبب
  /// تحديد الجودة من الإنكودر (bandwidth / cpu / other / none).
  Future<void> _readSenderStats() async {
    final participant = _room?.localParticipant;
    if (participant == null) return;

    LocalVideoTrack? camera;
    for (final publication in participant.videoTrackPublications) {
      final track = publication.track;
      if (publication.source == TrackSource.camera &&
          track is LocalVideoTrack) {
        camera = track;
        break;
      }
    }
    if (camera == null) {
      if (_senderStats.value.isNotEmpty) _senderStats.value = '';
      return;
    }

    try {
      final stats = await camera.getSenderStats();
      if (!mounted || stats.isEmpty) return;

      final now = DateTime.now();
      final totalBytes =
          stats.fold<num>(0, (acc, item) => acc + (item.bytesSent ?? 0));
      final elapsedMs = _prevSenderStatsAt == null
          ? 0
          : now.difference(_prevSenderStatsAt!).inMilliseconds;
      var bitrate = 0.0;
      if (_prevBytesSent != null && elapsedMs > 0) {
        final delta = totalBytes - _prevBytesSent!;
        if (delta >= 0) bitrate = (delta * 8 * 1000) / elapsedMs;
      }
      _prevBytesSent = totalBytes;
      _prevSenderStatsAt = now;

      // الطبقة العالية = أكبر مقاس
      final top = stats.reduce(
          (a, b) => (a.frameHeight ?? 0) >= (b.frameHeight ?? 0) ? a : b);
      final reason = top.qualityLimitationReason ?? 'none';

      _senderStats.value =
          '${stats.length} طبقة · ${(top.frameHeight ?? 0).toInt()}p · '
          '${(top.framesPerSecond ?? 0).round()} فريم · '
          '${(bitrate / 1000000).toStringAsFixed(2)} ميجا · $reason';

      debugPrint('[SENDER] layers=${stats.length} '
          'top=${top.frameWidth}x${top.frameHeight} fps=${top.framesPerSecond} '
          'reason=$reason bitrate=${(bitrate / 1000000).toStringAsFixed(2)}Mbps');
    } catch (e) {
      debugPrint('sender stats failed: $e');
    }
  }

  Widget _buildSharingBanner() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 130,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.cast_connected_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'بتشير شاشتك دلوقتي — افتح الـ PDF من برّه التطبيق',
                style: TextStyle(color: Colors.white, fontSize: context.sp(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomScrim() {
    final raisedHands = context
            .watch<LiveStreamingCubit>()
            .state
            .currentLive
            ?.raisedHands
            .length ??
        widget.liveSession.raisedHands.length;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          top: 26,
          bottom: MediaQuery.of(context).padding.bottom + 14,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xE6000000), Color(0x00000000)],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF161C24).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ControlButton(
                icon: _isMicOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                label: 'المايك',
                isOn: _isMicOn,
                onTap: _toggleMic,
              ),
              _ControlButton(
                icon: _isCameraOn
                    ? Icons.videocam_rounded
                    : Icons.videocam_off_rounded,
                label: 'الكاميرا',
                isOn: _isCameraOn,
                onTap: _toggleCamera,
              ),
              _ControlButton(
                icon: _isScreenSharing
                    ? Icons.stop_screen_share_rounded
                    : Icons.screen_share_rounded,
                label: _isScreenSharing ? 'إيقاف الشير' : 'شير سكرين',
                isOn: _isScreenSharing,
                highlightColor: AppColors.accent,
                busy: _isStartingShare,
                onTap: _toggleScreenShare,
              ),
              _ControlButton(
                icon: Icons.pan_tool_rounded,
                label: 'الأيدي',
                isOn: false,
                badge: raisedHands,
                onTap: _showRaisedHandsSheet,
              ),
              _ControlButton(
                icon: Icons.more_horiz_rounded,
                label: 'المنيو',
                isOn: false,
                onTap: _showOptionsSheet,
              ),
            ],
          ),
        ),
      ),
    );
  }

  DateTime get _startAnchor => _liveStartedAt ?? _openedAt;

  void _snack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==================== إنهاء البث ====================

  Future<void> _endLive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إنهاء البث'),
        content: const Text('هل تريد إنهاء البث؟ مش هيعرف حد يدخل بعد كده.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('إنهاء'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    if (_isScreenSharing) {
      await _stopScreenShare();
    }

    if (!mounted) return;
    final cubit = context.read<LiveStreamingCubit>();
    try {
      await cubit.endLiveSession(widget.liveSession.id);
    } catch (e) {
      debugPrint('end live failed: $e');
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  // ==================== المنيو ====================

  void _showOptionsSheet() {
    final cubit = context.read<LiveStreamingCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
          builder: (context, state) {
            final live = state.currentLive ?? widget.liveSession;
            final raisedHands = live.raisedHands.length;

            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFF151B23),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 10,
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.tune_rounded,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'خيارات البث',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: context.sp(15),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // عدّاد البث
                  ValueListenableBuilder<DateTime>(
                    valueListenable: _clock,
                    builder: (context, now, _) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E2836),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Row(
                        children: [
                          _StatBlock(
                            label: 'بدأ الساعة',
                            value: _formatClock(_startAnchor),
                          ),
                          _statDivider(),
                          _StatBlock(
                            label: 'الساعة دلوقتي',
                            value: _formatClock(now),
                          ),
                          _statDivider(),
                          _StatBlock(
                            label: 'المدة',
                            value:
                                _formatDuration(now.difference(_startAnchor)),
                            highlight: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _MenuTile(
                    icon: Icons.people_alt_rounded,
                    title: 'الحضور',
                    subtitle: 'مين دخل البث وقعد قد إيه',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _openAttendance();
                    },
                  ),
                  _MenuTile(
                    icon: Icons.pan_tool_rounded,
                    title: 'الأيدي المرفوعة',
                    subtitle: raisedHands == 0
                        ? 'مفيش حد رافع إيده'
                        : '$raisedHands طالب مستني',
                    badge: raisedHands,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showRaisedHandsSheet();
                    },
                  ),
                  if (!_isScreenSharing)
                    _MenuTile(
                      icon: Icons.cameraswitch_rounded,
                      title: 'تبديل الكاميرا',
                      subtitle: 'بين الكاميرا الخلفية والأمامية',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _switchCamera();
                      },
                    ),
                  _MenuTile(
                    icon: _isScreenSharing
                        ? Icons.stop_screen_share_rounded
                        : Icons.screen_share_rounded,
                    title:
                        _isScreenSharing ? 'إيقاف مشاركة الشاشة' : 'شير سكرين',
                    subtitle: 'اعرض ملف PDF أو أي حاجة على شاشتك للطلبة',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _toggleScreenShare();
                    },
                  ),
                  _MenuTile(
                    icon: Icons.call_end_rounded,
                    title: 'إنهاء البث',
                    subtitle: 'يقفل البث على الكل',
                    danger: true,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _endLive();
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _statDivider() => Container(
        width: 1,
        height: 34,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        color: Colors.white12,
      );

  void _openAttendance() {
    final live = context.read<LiveStreamingCubit>().state.currentLive ??
        widget.liveSession;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LiveAttendanceScreen(liveSession: live),
      ),
    );
  }

  // ==================== الأيدي المرفوعة ====================

  void _showRaisedHandsSheet() {
    final cubit = context.read<LiveStreamingCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
          builder: (context, state) {
            final live = state.currentLive ?? widget.liveSession;
            final raisedHands = live.raisedHands;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFF151B23),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 10,
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.pan_tool_rounded,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'الأيدي المرفوعة (${raisedHands.length})',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: context.sp(15),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (raisedHands.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          const Icon(Icons.back_hand_outlined,
                              color: Colors.white24, size: 44),
                          const SizedBox(height: 10),
                          Text(
                            'مفيش أيدي مرفوعة',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: context.sp(13),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: raisedHands.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final uid = raisedHands[index];
                          final hasMic = live.micPermissions[uid] ?? false;
                          return _HandTile(
                            uid: uid,
                            hasMic: hasMic,
                            nameFuture: _studentName(live.id, uid),
                            onGrant: () => context
                                .read<LiveStreamingCubit>()
                                .grantMic(live.roomName, uid),
                            onRevoke: () => context
                                .read<LiveStreamingCubit>()
                                .revokeMic(live.roomName, uid),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<String> _studentName(String liveId, String uid) {
    final cached = _studentNames[uid];
    if (cached != null) return Future.value(cached);
    return _resolveStudentName(liveId, uid).then((name) {
      _studentNames[uid] = name;
      return name;
    }).catchError((_) => 'طالب');
  }

  /// بنجرّب بالترتيب:
  /// 1) الاسم اللي الطالب كتبه بنفسه وقت رفع الإيد (lives/{id}/hand_names/{uid})
  /// 2) users where currentAuthUid == uid  (الطالب بيدخل anonymous، فالـ uid
  ///    مش هو doc id؛ المستند في users متسجل بـ studentCode)
  /// 3) users/{uid}  (حسابات الإيميل/الباسورد)
  /// 4) «طالب»
  Future<String> _resolveStudentName(String liveId, String uid) async {
    final firestore = FirebaseFirestore.instance;

    try {
      final handName = await firestore
          .collection('lives')
          .doc(liveId)
          .collection('hand_names')
          .doc(uid)
          .get();
      final reported = (handName.data()?['name'] ?? '') as String;
      if (reported.trim().isNotEmpty) return reported.trim();
    } catch (e) {
      debugPrint('hand_names lookup failed: $e');
    }

    Map<String, dynamic>? data;

    final byAuthUid = await firestore
        .collection('users')
        .where('currentAuthUid', isEqualTo: uid)
        .limit(1)
        .get();

    if (byAuthUid.docs.isNotEmpty) {
      data = byAuthUid.docs.first.data();
    } else {
      final direct = await firestore.collection('users').doc(uid).get();
      if (direct.exists) data = direct.data();
    }

    final rawName = (data?['name'] ??
        data?['studentName'] ??
        data?['fullName'] ??
        data?['displayName'] ??
        '') as String;
    final name = rawName.trim();
    return name.isEmpty ? 'طالب' : name;
  }

  // ==================== تنسيق الوقت ====================

  String _formatClock(DateTime time) {
    final hour24 = time.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = hour24 < 12 ? 'ص' : 'م';
    return '$hour12:$minute $suffix';
  }

  String _formatDuration(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}

// ==================== ودجات مساعدة ====================

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isOn;
  final VoidCallback onTap;
  final Color? highlightColor;
  final int? badge;
  final bool busy;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.isOn,
    required this.onTap,
    this.highlightColor,
    this.badge,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = isOn
        ? (highlightColor ?? Colors.white).withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.06);
    final iconColor = isOn ? (highlightColor ?? Colors.white) : Colors.white70;

    return GestureDetector(
      onTap: busy ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isOn
                        ? (highlightColor ?? Colors.white)
                            .withValues(alpha: 0.5)
                        : Colors.white12,
                  ),
                ),
                child: busy
                    ? const Padding(
                        padding: EdgeInsets.all(15),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white70,
                        ),
                      )
                    : Icon(icon, color: iconColor, size: 24),
              ),
              if (badge != null && badge! > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    constraints:
                        const BoxConstraints(minWidth: 18, minHeight: 18),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white70,
              fontSize: context.sp(10.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white24),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _StatBlock({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.white54, fontSize: context.sp(10.5)),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: highlight ? AppColors.accentLight : Colors.white,
              fontSize: context.sp(14),
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int? badge;
  final bool danger;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : Colors.white;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFF1E2836),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon,
                    color: danger ? AppColors.error : Colors.white70, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: color,
                          fontSize: context.sp(13),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: context.sp(10.5),
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null && badge! > 0)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const Icon(Icons.chevron_left_rounded,
                    color: Colors.white24, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HandTile extends StatefulWidget {
  final String uid;
  final bool hasMic;
  final Future<String> nameFuture;
  final Future<void> Function() onGrant;
  final Future<void> Function() onRevoke;

  const _HandTile({
    required this.uid,
    required this.hasMic,
    required this.nameFuture,
    required this.onGrant,
    required this.onRevoke,
  });

  @override
  State<_HandTile> createState() => _HandTileState();
}

class _HandTileState extends State<_HandTile> {
  bool _isBusy = false;

  Future<void> _run() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      if (widget.hasMic) {
        await widget.onRevoke();
      } else {
        await widget.onGrant();
      }
    } catch (e) {
      debugPrint('mic action failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMic = widget.hasMic;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2836),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white12,
            child: const Icon(Icons.person, color: Colors.white54, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FutureBuilder<String>(
              future: widget.nameFuture,
              builder: (context, snapshot) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    snapshot.data ?? '...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: context.sp(12.5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasMic ? 'المايك مفتوح' : 'مستني المايك',
                    style: TextStyle(
                      color: hasMic ? AppColors.accentLight : Colors.white38,
                      fontSize: context.sp(10.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 88,
            child: TextButton.icon(
              onPressed: _isBusy ? null : _run,
              icon: _isBusy
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white70,
                      ),
                    )
                  : Icon(
                      hasMic ? Icons.mic_off_rounded : Icons.mic_rounded,
                      size: 16,
                    ),
              label: Text(
                _isBusy ? '...' : (hasMic ? 'سحب' : 'منح'),
                style: TextStyle(fontSize: context.sp(11.5)),
              ),
              style: TextButton.styleFrom(
                foregroundColor:
                    hasMic ? AppColors.error : AppColors.accentLight,
                backgroundColor: (hasMic ? AppColors.error : AppColors.accent)
                    .withValues(alpha: 0.12),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
