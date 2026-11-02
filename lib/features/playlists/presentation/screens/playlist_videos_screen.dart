// ignore_for_file: deprecated_member_use, avoid_print

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import '../../../../core/di/injection.dart';
import '../../data/models/access_type.dart';
import '../../data/models/video_model.dart'; // ✅ إضافة VideoModel
import '../cubit/videos_cubit.dart';
import '../cubit/videos_state.dart';
import '../widgets/video_card.dart';
import './video_player_screen.dart';
import './add_video_screen.dart';

class PlaylistVideosScreen extends StatefulWidget {
  final String teacherId;
  final String playlistId;
  final String? playlistTitle;
  final String? currentUserId;
  final String? currentUserRole;
  final bool isGuest;
  final AccessType? playlistAccessType;

  const PlaylistVideosScreen({
    super.key,
    required this.teacherId,
    required this.playlistId,
    this.playlistTitle,
    this.currentUserId,
    this.currentUserRole,
    this.isGuest = false,
    this.playlistAccessType,
  });

  @override
  State<PlaylistVideosScreen> createState() => _PlaylistVideosScreenState();
}

class _PlaylistVideosScreenState extends State<PlaylistVideosScreen> {
  late final VideosCubit _cubit;
  final ScrollController _scrollController = ScrollController();
  bool _isVerifyingSubscription = true;
  bool _hasActiveSubscription = false;
  
  // Check if user is the teacher
  bool get _isTeacher => 
      widget.currentUserRole == 'teacher' && 
      widget.currentUserId == widget.teacherId;
  
  // Check if videos should be shown based on access type
  bool get _canViewVideos {
    // Teacher can always view
    if (_isTeacher) return true;
    
    // If no access type specified (backward compatibility), allow
    if (widget.playlistAccessType == null) return true;
    
    // FREE_FOR_ALL - everyone can view
    if (widget.playlistAccessType == AccessType.FREE_FOR_ALL) return true;
    
    // Guest restrictions
    if (widget.isGuest) {
      // Guests can only view FREE_FOR_ALL
      return widget.playlistAccessType == AccessType.FREE_FOR_ALL;
    }
    
    // For PAID playlists, check subscription
    if (widget.playlistAccessType == AccessType.PAID_FOR_ALL ||
        widget.playlistAccessType == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED) {
      return _hasActiveSubscription;
    }
    
    // Logged in users can view all except need to check enrollment for specific types
    // For now, we'll allow viewing and handle payment/enrollment checks in video player
    return true;
  }

  @override
  void initState() {
    super.initState();
    _cubit = getIt();
    
    // Verify subscription for paid playlists
    _verifySubscription();
    
    _scrollController.addListener(_onScroll);
  }
  
  Future<void> _verifySubscription() async {
    // Teacher always has access
    if (_isTeacher) {
      setState(() {
        _isVerifyingSubscription = false;
        _hasActiveSubscription = true;
      });
      _loadVideos();
      return;
    }
    
    // FREE_FOR_ALL - no subscription needed
    if (widget.playlistAccessType == null ||
        widget.playlistAccessType == AccessType.FREE_FOR_ALL) {
      setState(() {
        _isVerifyingSubscription = false;
        _hasActiveSubscription = true;
      });
      _loadVideos();
      return;
    }
    
    // For PAID playlists, verify active subscription with device binding
    if (widget.playlistAccessType == AccessType.PAID_FOR_ALL ||
        (widget.playlistAccessType == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED && 
         widget.isGuest)) {
      try {
        final deviceId = await _getDeviceId();
        
        final subscriptionsQuery = await FirebaseFirestore.instance
            .collection('playlist_subscriptions')
            .where('playlistId', isEqualTo: widget.playlistId)
            .where('teacherId', isEqualTo: widget.teacherId)
            .where('status', isEqualTo: 'active')
            .where('isActive', isEqualTo: true)
            .where('deviceId', isEqualTo: deviceId)
            .limit(1)
            .get();
        
        final hasActiveSubscription = subscriptionsQuery.docs.isNotEmpty;
        
        setState(() {
          _isVerifyingSubscription = false;
          _hasActiveSubscription = hasActiveSubscription;
        });
        
        if (hasActiveSubscription) {
          _loadVideos();
        }
      } catch (e) {
        print('Error verifying subscription: $e');
        setState(() {
          _isVerifyingSubscription = false;
          _hasActiveSubscription = false;
        });
      }
    } else {
      // FREE_FOR_ENROLLED - allow for now (enrollment check would be here)
      setState(() {
        _isVerifyingSubscription = false;
        _hasActiveSubscription = true;
      });
      _loadVideos();
    }
  }
  
  Future<String> _getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    String deviceId = '';

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? '';
      } else if (Platform.isWindows) {
        final windowsInfo = await deviceInfo.windowsInfo;
        deviceId = windowsInfo.deviceId;
      } else if (Platform.isMacOS) {
        final macInfo = await deviceInfo.macOsInfo;
        deviceId = macInfo.systemGUID ?? '';
      } else if (Platform.isLinux) {
        final linuxInfo = await deviceInfo.linuxInfo;
        deviceId = linuxInfo.machineId ?? '';
      }
    } catch (e) {
      print('Error getting device ID: $e');
      deviceId = 'unknown';
    }

    return deviceId;
  }
  
  void _loadVideos() {
    if (_canViewVideos) {
      _cubit.loadVideos(
        teacherId: widget.teacherId,
        playlistId: widget.playlistId,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cubit.close();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _cubit.loadMoreVideos(
        teacherId: widget.teacherId,
        playlistId: widget.playlistId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while verifying subscription
    if (_isVerifyingSubscription) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            widget.playlistTitle ?? 'الفيديوهات',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('جاري التحقق من الاشتراك...'),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          widget.playlistTitle ?? 'الفيديوهات',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: !_canViewVideos
          ? _buildAccessDeniedView()
          : BlocProvider.value(
              value: _cubit,
              child: BlocConsumer<VideosCubit, VideosState>(
                listener: (context, state) {
                  if (state is VideosError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(state.message), backgroundColor: Colors.red),
                    );
                  } else if (state is VideoDeleted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حذف الفيديو بنجاح')),
                    );
                    _cubit.loadVideos(
                      teacherId: widget.teacherId,
                      playlistId: widget.playlistId,
                    );
                  } else if (state is VideoCreated) {
                    _cubit.loadVideos(
                      teacherId: widget.teacherId,
                      playlistId: widget.playlistId,
                    );
                  }
                },
                builder: (context, state) {
                  if (state is VideosLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is VideosLoaded || state is VideosLoadingMore) {
                    final videos = state is VideosLoaded
                        ? state.videos
                        : (state as VideosLoadingMore).currentVideos;

                    if (videos.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.video_library, size: 80, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'لا توجد فيديوهات بعد',
                              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async {
                        _cubit.loadVideos(
                          teacherId: widget.teacherId,
                          playlistId: widget.playlistId,
                        );
                      },
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: videos.length + (state is VideosLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == videos.length) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          final video = videos[index];
                          return VideoCard(
                            video: video,
                            onTap: () {
                              // Prepare playlist for video player
                              final playlist = videos.map((v) => {
                                'videoId': v.videoId,
                                'title': v.title,
                              }).toList();
                              
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => VideoPlayerScreen(
                                    videoId: video.videoId,
                                    videoTitle: video.title,
                                    videoDescription: video.description.isNotEmpty ? video.description : null,
                                    teacherName: video.teacherName,
                                    viewCount: video.viewCount,
                                    playlist: playlist,
                                    currentIndex: index,
                                  ),
                                ),
                              );
                            },
                            onEdit: _isTeacher
                                ? () => _showEditVideoDialog(video) // ✅ استدعاء دالة التعديل
                                : null,
                            onDelete: _isTeacher
                                ? () => _showDeleteDialog(video.id)
                                : null,
                            showActions: _isTeacher,
                          );
                        },
                      ),
                    );
                  }

                  return const SizedBox();
                },
              ),
            ),
      floatingActionButton: _isTeacher
          ? FloatingActionButton.extended(
              onPressed: _showAddVideoDialog,
              icon: const Icon(Icons.add),
              label: const Text('فيديو جديد'),
            )
          : null,
    );
  }
  
  Widget _buildAccessDeniedView() {
    String message;
    String actionText;
    
    if (widget.isGuest) {
      message = 'يجب تسجيل الدخول لمشاهدة هذه الفيديوهات';
      actionText = 'تسجيل الدخول';
    } else {
      message = 'هذه الفيديوهات غير متاحة لك حالياً';
      actionText = 'العودة';
    }
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (widget.playlistAccessType != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'نوع الوصول:',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.playlistAccessType!.displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
            ElevatedButton.icon(
              onPressed: () {
                if (widget.isGuest) {
                  // Navigate to login
                  Navigator.of(context).pushReplacementNamed('/role-selection');
                } else {
                  Navigator.of(context).pop();
                }
              },
              icon: Icon(widget.isGuest ? Icons.login : Icons.arrow_back),
              label: Text(actionText),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(String videoId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الفيديو'),
        content: const Text('هل أنت متأكد من حذف هذا الفيديو؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (result == true) {
      _cubit.deleteVideo(
        teacherId: widget.teacherId,
        playlistId: widget.playlistId,
        videoId: videoId,
      );
    }
  }

  Future<void> _showAddVideoDialog() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _cubit,
          child: AddVideoScreen(
            teacherId: widget.teacherId,
            playlistId: widget.playlistId,
          ),
        ),
      ),
    );

    if (result == true && mounted) {
      _cubit.loadVideos(
        teacherId: widget.teacherId,
        playlistId: widget.playlistId,
      );
    }
  }

  // ✅ دالة جديدة للتعديل
  Future<void> _showEditVideoDialog(VideoModel video) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _cubit,
          child: AddVideoScreen(
            teacherId: widget.teacherId,
            playlistId: widget.playlistId,
            videoToEdit: video, // ✅ تمرير البيانات للتعديل
          ),
        ),
      ),
    );

    if (result == true && mounted) {
      _cubit.loadVideos(
        teacherId: widget.teacherId,
        playlistId: widget.playlistId,
      );
    }
  }
}

