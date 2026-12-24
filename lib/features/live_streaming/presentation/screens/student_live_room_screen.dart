import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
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

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _stateSub = context.read<LiveStreamingCubit>().stream.listen(_onLiveStateChanged);
    _initializeRoom();
  }

  @override
  void dispose() {
    _stateSub?.cancel();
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
      setState(() {
        _isConnecting = false;
        _hasError = true;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _connectToRoom(String url, String token) async {
    try {
      _room = Room(
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );

      await _room!.connect(url, token);

      _room!.addListener(_onRoomUpdate);

      // Listen for teacher's video track
      for (var participant in _room!.remoteParticipants.values) {
        _setupParticipant(participant);
      }

      setState(() {
        _isConnecting = false;
      });
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _hasError = true;
        _errorMessage = 'فشل الاتصال بالبث: ${e.toString()}';
      });
    }
  }

  void _setupParticipant(RemoteParticipant participant) {
    setState(() {
      _teacherParticipant = participant;
    });

    participant.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _onRoomUpdate() {
    if (_room == null || !mounted) return;

    // Update teacher participant
    if (_teacherParticipant == null && _room!.remoteParticipants.isNotEmpty) {
      _setupParticipant(_room!.remoteParticipants.values.first);
    }

    setState(() {});
  }

  Future<void> _disconnectFromRoom() async {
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
        await cubit.raiseHand(widget.liveId);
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

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final raised = live.raisedHands.contains(uid);
    if (raised != _isHandRaised) {
      setState(() => _isHandRaised = raised);
    }

    final hasMic = live.micPermissions[uid] ?? false;
    if (!hasMic && _isMicEnabled) {
      _isMicEnabled = false;
      _room?.localParticipant?.setMicrophoneEnabled(false);
      setState(() {});
    }
    if (hasMic && !_micGrantNotified) {
      _micGrantNotified = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المدرس فتحلك المايك — دوس على زرار المايك واتكلم'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    if (!hasMic) _micGrantNotified = false;
  }

  Future<void> _toggleMic() async {
    if (_room?.localParticipant == null) return;

    if (!_isMicEnabled && !_hasMicPermission()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ارفع إيدك واستنى المدرس يفتحلك المايك'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      await _room!.localParticipant!.setMicrophoneEnabled(!_isMicEnabled);
      setState(() {
        _isMicEnabled = !_isMicEnabled;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الميكروفون: ${e.toString()}')),
        );
      }
    }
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
            _ControlButton(
              icon: _isMicEnabled ? Icons.mic : Icons.mic_off,
              label: 'الميكروفون',
              isActive: _isMicEnabled,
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
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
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

  /// Prefers the teacher's screen-share track when available, otherwise
  /// falls back to the first published video track (camera).
  RemoteVideoTrack? _pickPreferredTeacherVideo() {
    final participant = _teacherParticipant;
    if (participant == null) return null;

    for (final publication in participant.videoTrackPublications) {
      if (publication.source == TrackSource.screenShareVideo &&
          publication.track != null) {
        return publication.track as RemoteVideoTrack;
      }
    }
    for (final publication in participant.videoTrackPublications) {
      if (publication.track != null) {
        return publication.track as RemoteVideoTrack;
      }
    }
    return null;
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

    return VideoTrackRenderer(
      videoTrack as VideoTrack,
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color? activeColor;
  final Color? backgroundColor;
  final VoidCallback onPressed;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.isActive,
    this.activeColor,
    this.backgroundColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ??
        (isActive
            ? (activeColor ?? Colors.blue)
            : Colors.white.withValues(alpha: 0.3));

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
              child: Icon(
                icon,
                color: Colors.white,
                size: 28,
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
