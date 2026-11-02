// ignore_for_file: depend_on_referenced_packages, use_super_parameters, avoid_print, prefer_final_fields

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Video Player using WebView to hide YouTube branding
class VideoPlayerWebViewScreen extends StatefulWidget {
  final String videoId;
  final String videoTitle;
  final String? videoDescription;
  final String? teacherName;
  final int? viewCount;
  final List<Map<String, String>>? playlist;
  final int? currentIndex;

  const VideoPlayerWebViewScreen({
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
  State<VideoPlayerWebViewScreen> createState() =>
      _VideoPlayerWebViewScreenState();
}

class _VideoPlayerWebViewScreenState extends State<VideoPlayerWebViewScreen> {
  late int _currentIndex;
  InAppWebViewController? _webViewController;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex ?? 0;
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  String _getVideoId() {
    if (widget.playlist != null && widget.playlist!.isNotEmpty) {
      return widget.playlist![_currentIndex]['videoId']!;
    }
    return widget.videoId;
  }

  String _getVideoTitle() {
    if (widget.playlist != null && widget.playlist!.isNotEmpty) {
      return widget.playlist![_currentIndex]['title']!;
    }
    return widget.videoTitle;
  }

  /// Generate YouTube iframe with parameters to hide branding
  String _generateHtml(String videoId) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    * {
      margin: 0;
      padding: 0;
      box-sizing: border-box;
    }
    body {
      background: #000;
      overflow: hidden;
    }
    #player {
      width: 100vw;
      height: 100vh;
    }
  </style>
</head>
<body>
  <div id="player"></div>
  
  <script>
    var tag = document.createElement('script');
    tag.src = "https://www.youtube.com/iframe_api";
    var firstScriptTag = document.getElementsByTagName('script')[0];
    firstScriptTag.parentNode.insertBefore(tag, firstScriptTag);
    
    var player;
    function onYouTubeIframeAPIReady() {
      player = new YT.Player('player', {
        height: '100%',
        width: '100%',
        videoId: '$videoId',
        playerVars: {
          'playsinline': 1,
          'autoplay': 1,
          'controls': 1,
          'modestbranding': 1,      // ✅ إخفاء شعار YouTube
          'rel': 0,                  // ✅ عدم إظهار فيديوهات مقترحة
          'showinfo': 0,             // ✅ إخفاء معلومات الفيديو
          'iv_load_policy': 3,       // ✅ إخفاء الشروحات
          'cc_load_policy': 0,       // ✅ إخفاء الترجمة
          'fs': 1,                   // ✅ زرار Full Screen
          'disablekb': 0,            // ✅ تفعيل الكيبورد
          'enablejsapi': 1,          // ✅ تفعيل JavaScript API
        },
        events: {
          'onReady': onPlayerReady,
          'onStateChange': onPlayerStateChange
        }
      });
    }
    
    function onPlayerReady(event) {
      // Auto play
      event.target.playVideo();
    }
    
    function onPlayerStateChange(event) {
      // يمكن إضافة events هنا لاحقاً
    }
    
    // Expose functions to Flutter
    window.playVideo = function() {
      if (player) player.playVideo();
    };
    
    window.pauseVideo = function() {
      if (player) player.pauseVideo();
    };
    
    window.seekTo = function(seconds) {
      if (player) player.seekTo(seconds, true);
    };
    
    window.getCurrentTime = function() {
      if (player) return player.getCurrentTime();
      return 0;
    };
    
    window.getDuration = function() {
      if (player) return player.getDuration();
      return 0;
    };
    
    window.setPlaybackRate = function(rate) {
      if (player) player.setPlaybackRate(rate);
    };
  </script>
</body>
</html>
''';
  }

  void _playNext() {
    if (widget.playlist != null && _currentIndex < widget.playlist!.length - 1) {
      setState(() {
        _currentIndex++;
      });
      _loadVideo(_getVideoId());
    }
  }

  void _playPrevious() {
    if (widget.playlist != null && _currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
      _loadVideo(_getVideoId());
    }
  }

  void _loadVideo(String videoId) {
    final html = _generateHtml(videoId);
    _webViewController?.loadData(data: html, mimeType: 'text/html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _isFullScreen
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              title: Text(
                _getVideoTitle(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
      body: Column(
        children: [
          // Video Player
          AspectRatio(
            aspectRatio: 16 / 9,
            child: InAppWebView(
              initialData: InAppWebViewInitialData(
                data: _generateHtml(_getVideoId()),
                mimeType: 'text/html',
              ),
              initialSettings: InAppWebViewSettings(
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                transparentBackground: true,
                supportZoom: false,
                useWideViewPort: true,
                loadWithOverviewMode: true,
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onLoadStop: (controller, url) {
                print('✅ Video loaded successfully');
              },
              onConsoleMessage: (controller, consoleMessage) {
                print('🎬 Console: ${consoleMessage.message}');
              },
            ),
          ),

          // Controls & Info
          if (!_isFullScreen)
            Expanded(
              child: Container(
                color: Colors.white,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Video Info Section
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (widget.teacherName != null) ...[
                                  Icon(Icons.person, size: 16, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.teacherName!,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                ],
                                if (widget.viewCount != null) ...[
                                  Icon(Icons.visibility, size: 16, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${widget.viewCount} مشاهدة',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (widget.videoDescription != null &&
                                widget.videoDescription!.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 8),
                              Text(
                                widget.videoDescription!,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[800],
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Playlist Navigation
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

                      // Playlist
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
                                  fontWeight: isCurrentVideo
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isCurrentVideo
                                      ? Theme.of(context).primaryColor
                                      : null,
                                ),
                              ),
                              trailing: isCurrentVideo
                                  ? const Icon(Icons.play_circle_filled,
                                      color: Colors.red)
                                  : null,
                              onTap: () {
                                if (!isCurrentVideo) {
                                  setState(() {
                                    _currentIndex = index;
                                  });
                                  _loadVideo(video['videoId']!);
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
            ),
        ],
      ),
    );
  }
}

