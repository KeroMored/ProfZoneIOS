// ignore_for_file: avoid_print, use_super_parameters

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:no_screenshot/no_screenshot.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String videoTitle;
  final String? videoDescription;
  final String? teacherName;
  final int? viewCount;
  final List<Map<String, String>>? playlist;
  final int? currentIndex;

  const VideoPlayerScreen({
    Key? key,
    required this.videoId,
    required this.videoTitle,
    this.videoDescription,
    this.teacherName,
    this.viewCount,
    this.playlist,
    this.currentIndex,
  }) : super(key: key);

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late YoutubePlayerController _controller;
  late int _currentIndex;
  bool _isFullScreen = false;
  final _noScreenshot = NoScreenshot.instance;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex ?? 0;
    _initializePlayer(widget.videoId);
    _enableScreenSecurity();
  }

  Future<void> _enableScreenSecurity() async {
    try {
      await _noScreenshot.screenshotOff();
      print('✅ Screenshot protection enabled');
    } catch (e) {
      print('❌ Error enabling screenshot protection: $e');
    }
  }

  Future<void> _disableScreenSecurity() async {
    try {
      await _noScreenshot.screenshotOn();
      print('✅ Screenshot protection disabled');
    } catch (e) {
      print('❌ Error disabling screenshot protection: $e');
    }
  }

  void _initializePlayer(String videoId) {
    _controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: false,
        hideControls: false,
        controlsVisibleAtStart: true,
        disableDragSeek: false,
        hideThumbnail: true,
        showLiveFullscreenButton: false,
        forceHD: false,
        useHybridComposition: true,
      ),
    )..addListener(_playerListener);
  }

  void _playerListener() {
    if (_controller.value.isFullScreen != _isFullScreen) {
      setState(() {
        _isFullScreen = _controller.value.isFullScreen;
      });
    }
  }

  @override
  void dispose() {
    _disableScreenSecurity();
    _controller.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _playNext() {
    if (widget.playlist != null && _currentIndex < widget.playlist!.length - 1) {
      setState(() {
        _currentIndex++;
        _controller.load(widget.playlist![_currentIndex]['videoId']!);
      });
    }
  }

  void _playPrevious() {
    if (widget.playlist != null && _currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _controller.load(widget.playlist![_currentIndex]['videoId']!);
      });
    }
  }

  void _seekForward() {
    final currentPosition = _controller.value.position.inSeconds;
    _controller.seekTo(Duration(seconds: currentPosition + 10));
  }

  void _seekBackward() {
    final currentPosition = _controller.value.position.inSeconds;
    final newPosition = currentPosition - 10;
    _controller.seekTo(Duration(seconds: newPosition > 0 ? newPosition : 0));
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerBuilder(
      player: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        progressIndicatorColor: Colors.red,
        progressColors: const ProgressBarColors(
          playedColor: Colors.red,
          handleColor: Colors.redAccent,
        ),
        onReady: () {},
      ),
      builder: (context, player) {
        return Scaffold(
          appBar: _isFullScreen
              ? null
              : AppBar(
                  title: Text(
                    widget.playlist != null
                        ? widget.playlist![_currentIndex]['title']!
                        : widget.videoTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
          body: Column(
            children: [
              GestureDetector(
                onDoubleTapDown: (details) {
                  final width = MediaQuery.of(context).size.width;
                  if (details.localPosition.dx < width / 2) {
                    _seekBackward();
                  } else {
                    _seekForward();
                  }
                },
                child: player,
              ),
              if (!_isFullScreen) ...[
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.videoDescription != null &&
                                  widget.videoDescription!.isNotEmpty) ...[
                                Text(
                                  widget.videoDescription!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[800],
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          ),
                        ),
                        
                        if (widget.playlist != null &&
                            widget.playlist!.length > 1) ...[
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 8.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _currentIndex > 0
                                        ? _playPrevious
                                        : null,
                                    icon: const Icon(Icons.skip_previous),
                                    label: const Text('السابق'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _currentIndex <
                                            widget.playlist!.length - 1
                                        ? _playNext
                                        : null,
                                    icon: const Icon(Icons.skip_next),
                                    label: const Text('التالي'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        
                        if (widget.playlist != null &&
                            widget.playlist!.length > 1) ...[
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'قائمة التشغيل (${widget.playlist!.length} فيديوهات)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: widget.playlist!.length,
                            itemBuilder: (context, index) {
                              final video = widget.playlist![index];
                              final isCurrentVideo = index == _currentIndex;
                              
                              return ListTile(
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isCurrentVideo
                                        ? Theme.of(context).primaryColor
                                        : Colors.grey[300],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        color: isCurrentVideo
                                            ? Colors.white
                                            : Colors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  video['title']!,
                                  style: TextStyle(
                                    fontWeight:
                                        isCurrentVideo ? FontWeight.bold : FontWeight.normal,
                                    color: isCurrentVideo
                                        ? Theme.of(context).primaryColor
                                        : null,
                                  ),
                                ),
                                trailing: isCurrentVideo
                                    ? const Icon(Icons.play_circle_filled, color: Colors.red)
                                    : null,
                                onTap: () {
                                  if (!isCurrentVideo) {
                                    setState(() {
                                      _currentIndex = index;
                                      _controller.load(video['videoId']!);
                                    });
                                  }
                                },
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

