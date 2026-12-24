import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/live_session_model.dart';
import '../cubit/live_streaming_cubit.dart';

class TeacherLiveRoomScreen extends StatefulWidget {
  final LiveSessionModel liveSession;

  const TeacherLiveRoomScreen({
    super.key,
    required this.liveSession,
  });

  @override
  State<TeacherLiveRoomScreen> createState() => _TeacherLiveRoomScreenState();
}

class _TeacherLiveRoomScreenState extends State<TeacherLiveRoomScreen> {
  Room? _room;
  LocalVideoTrack? _localVideoTrack;
  LocalAudioTrack? _localAudioTrack;
  LocalVideoTrack? _screenShareTrack;
  bool _isConnecting = true;
  bool _isMicOn = true;
  bool _isCameraOn = true;
  bool _isScreenSharing = false;
  EventsListener<RoomEvent>? _listener;
  
  // Timer for duration
  Timer? _durationTimer;
  Duration _liveDuration = Duration.zero;
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    
    // Start timer
    _startTime = DateTime.now();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _liveDuration = DateTime.now().difference(_startTime!);
        });
      }
    });
    
    // Load live session to listen for updates (raised hands, mic permissions)
    context.read<LiveStreamingCubit>().loadLiveSession(widget.liveSession.id);
    
    _connectToRoom();
  }

  Future<void> _connectToRoom() async {
    try {
      // Get token from Cloud Function
      final tokenData = await context.read<LiveStreamingCubit>().getLiveKitToken(
            roomName: widget.liveSession.roomName,
            role: 'teacher',
          );

      if (tokenData == null) {
        throw Exception('Failed to get token');
      }

      // Create room
      _room = Room();

      // Listen to room events
      _listener = _room!.createListener();
      _listener!.on<RoomConnectedEvent>((event) {
        print('🎉 Connected to room');
      });
      _listener!.on<ParticipantConnectedEvent>((event) {
        print('👤 Participant joined: ${event.participant.identity}');
        setState(() {});
      });
      _listener!.on<ParticipantDisconnectedEvent>((event) {
        print('👋 Participant left: ${event.participant.identity}');
        setState(() {});
      });

      // Connect to room
      await _room!.connect(
        tokenData['wsUrl'],
        tokenData['token'],
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
        ),
      );

      // Enable camera and mic
      await _enableCameraAndMic();

      if (mounted) {
        setState(() {
          _isConnecting = false;
        });
      }
    } catch (e) {
      print('❌ Connection error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل الاتصال: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _enableCameraAndMic() async {
    try {
      // Enable rear camera with optimized settings for writing on paper
      _localVideoTrack = await LocalVideoTrack.createCameraTrack(
        CameraCaptureOptions(
          cameraPosition: CameraPosition.back, // Rear camera
          params: VideoParameters(
            dimensions: VideoDimensions(1280, 720),
            encoding: VideoEncoding(
              maxBitrate: 600000, // 600 kbps - optimized for bandwidth
              maxFramerate: 15,
            ),
          ),
        ),
      );

      _localAudioTrack = await LocalAudioTrack.create();

      await _room!.localParticipant?.publishVideoTrack(_localVideoTrack!);
      await _room!.localParticipant?.publishAudioTrack(_localAudioTrack!);
    } catch (e) {
      print('❌ Camera/Mic error: $e');
    }
  }

  Future<void> _toggleMic() async {
    if (_isMicOn) {
      await _room!.localParticipant?.setMicrophoneEnabled(false);
    } else {
      await _room!.localParticipant?.setMicrophoneEnabled(true);
    }
    setState(() {
      _isMicOn = !_isMicOn;
    });
  }

  Future<void> _toggleCamera() async {
    if (_isCameraOn) {
      await _room!.localParticipant?.setCameraEnabled(false);
    } else {
      await _room!.localParticipant?.setCameraEnabled(true);
    }
    setState(() {
      _isCameraOn = !_isCameraOn;
    });
  }

  Future<void> _switchCamera() async {
    if (_localVideoTrack != null) {
      // Toggle between front and back camera
      final options = _localVideoTrack!.currentOptions as CameraCaptureOptions;
      final newPosition = options.cameraPosition == CameraPosition.front
          ? CameraPosition.back
          : CameraPosition.front;
      
      await _localVideoTrack!.setCameraPosition(newPosition);
      setState(() {});
    }
  }

  Future<void> _toggleScreenShare() async {
    final localParticipant = _room?.localParticipant;
    if (localParticipant == null) return;

    try {
      if (_isScreenSharing) {
        // Stops, unpublishes and disposes the screen track internally.
        await localParticipant.setScreenShareEnabled(false);
        _screenShareTrack = null;
        if (mounted) {
          setState(() {
            _isScreenSharing = false;
          });
        }
      } else {
        // Wrap permission request in try-catch to handle cancellation
        try {
          final publication = await localParticipant.setScreenShareEnabled(
            true,
            screenShareCaptureOptions: const ScreenShareCaptureOptions(
              useiOSBroadcastExtension: true,
            ),
          );
          // Keep a local reference only for rendering the shared screen.
          _screenShareTrack = publication?.track as LocalVideoTrack?;
          if (mounted) {
            setState(() {
              _isScreenSharing = true;
            });
          }
        } on Exception catch (e) {
          // User cancelled permission or permission denied - handle gracefully
          print('⚠️ Screen share permission cancelled or denied: $e');
          if (mounted) {
            // Don't show error if user just cancelled
            if (!e.toString().contains('cancel')) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم إلغاء مشاركة الشاشة'),
                  duration: Duration(seconds: 2),
                ),
              );
            }
          }
          return; // Exit gracefully without crashing
        }
      }
    } catch (e) {
      print('❌ Screen share error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ في مشاركة الشاشة'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _endLive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنهاء الـ Live'),
        content: const Text('هل تريد إنهاء الـ Live؟ لن يتمكن الطلاب من الدخول بعد ذلك.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('إنهاء'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<LiveStreamingCubit>().endLiveSession(widget.liveSession.id);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _room?.disconnect();
    _room?.dispose();
    _listener?.dispose();
    _localVideoTrack?.dispose();
    _localAudioTrack?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isConnecting) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 20),
              Text(
                'جاري الاتصال...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: context.sp(16),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Video preview
          if (_isScreenSharing && _screenShareTrack != null)
            VideoTrackRenderer(_screenShareTrack!)
          else if (_localVideoTrack != null)
            VideoTrackRenderer(_localVideoTrack!)
          else
            Container(
              color: Colors.black,
              child: Center(
                child: Icon(
                  Icons.videocam_off,
                  size: context.w(20),
                  color: Colors.white54,
                ),
              ),
            ),

          // Top bar
          _buildTopBar(),

          // Bottom controls
          _buildBottomControls(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          left: 20,
          right: 20,
          bottom: 10,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.7),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          children: [
            // Live indicator
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'مباشر',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Viewer count
            Builder(
              builder: (context) {
                final participants = _room?.remoteParticipants.length ?? 0;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.remove_red_eye,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$participants',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const Spacer(),
            // Close button
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: _endLive,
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
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 20,
          left: 20,
          right: 20,
          top: 20,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withOpacity(0.7),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Mic button
            _buildControlButton(
              icon: _isMicOn ? Icons.mic : Icons.mic_off,
              label: 'المايك',
              onTap: _toggleMic,
              isActive: _isMicOn,
            ),
            // Camera button
            _buildControlButton(
              icon: _isCameraOn ? Icons.videocam : Icons.videocam_off,
              label: 'الكاميرا',
              onTap: _toggleCamera,
              isActive: _isCameraOn,
            ),
            // Screen share button
            _buildControlButton(
              icon: _isScreenSharing ? Icons.stop_screen_share : Icons.screen_share,
              label: 'الشاشة',
              onTap: _toggleScreenShare,
              isActive: !_isScreenSharing,
              color: _isScreenSharing ? Colors.green : null,
            ),
            // More options menu
            _buildMoreMenu(),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreMenu() {
    return PopupMenuButton<String>(
      icon: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.more_vert,
          color: Colors.white,
          size: 24,
        ),
      ),
      color: const Color(0xFF2C2C2C),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (context) => [
        // Switch camera
        if (!_isScreenSharing)
          PopupMenuItem<String>(
            value: 'switch_camera',
            child: const Row(
              children: [
                Icon(Icons.cameraswitch, color: Colors.white),
                SizedBox(width: 12),
                Text('تبديل الكاميرا', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        // Raised hands
        PopupMenuItem<String>(
          value: 'raised_hands',
          child: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
            builder: (context, state) {
              final raisedHands = state.currentLive?.raisedHands.length ?? 0;
              return Row(
                children: [
                  const Icon(Icons.pan_tool, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text('الأيدي المرفوعة', style: TextStyle(color: Colors.white)),
                  if (raisedHands > 0) ...[
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$raisedHands',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        // End live
        const PopupMenuItem<String>(
          value: 'end_live',
          child: Row(
            children: [
              Icon(Icons.call_end, color: Colors.red),
              SizedBox(width: 12),
              Text('إنهاء البث', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        switch (value) {
          case 'switch_camera':
            _switchCamera();
            break;
          case 'raised_hands':
            _showRaisedHandsSheet();
            break;
          case 'end_live':
            _endLive();
            break;
        }
      },
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = true,
    Color? color,
    int? badge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color ??
                      (isActive
                          ? Colors.white.withOpacity(0.3)
                          : Colors.red.withOpacity(0.3)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              if (badge != null && badge > 0)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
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
      ),
    );
  }

  void _showRaisedHandsSheet() {
    final cubit = context.read<LiveStreamingCubit>(); // Get cubit before showModalBottomSheet
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => BlocProvider.value(
        value: cubit, // Provide the cubit to the sheet
        child: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
          builder: (context, state) {
            final currentLive = state.currentLive ?? widget.liveSession;
            final raisedHands = currentLive.raisedHands;

            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الأيدي المرفوعة (${raisedHands.length})',
                    style: TextStyle(
                      fontSize: context.sp(18),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (raisedHands.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('لا توجد أيدي مرفوعة'),
                      ),
                    )
                  else
                    ...raisedHands.map((studentUid) {
                      final hasMic = currentLive.micPermissions[studentUid] ?? false;
                      return ListTile(
                        leading: const Icon(Icons.pan_tool, color: Colors.orange),
                        title: Text('طالب $studentUid'),
                        subtitle: Text(hasMic ? 'لديه المايك' : 'بدون مايك'),
                        trailing: ElevatedButton.icon(
                          onPressed: () async {
                            if (hasMic) {
                              await context.read<LiveStreamingCubit>().revokeMic(
                                    widget.liveSession.roomName,
                                    studentUid,
                                  );
                            } else {
                              await context.read<LiveStreamingCubit>().grantMic(
                                    widget.liveSession.roomName,
                                    studentUid,
                                  );
                            }
                          },
                          icon: Icon(hasMic ? Icons.mic_off : Icons.mic),
                          label: Text(hasMic ? 'إيقاف' : 'منح'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                hasMic ? Colors.red : AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      );
                    }).toList(),
                ],
              ),
            );
          },
        ),
      ), // BlocProvider.value
    ); // showModalBottomSheet
  }
}
