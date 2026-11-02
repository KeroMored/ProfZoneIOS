import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/video_model.dart';

class VideoCard extends StatelessWidget {
  final VideoModel video;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showActions;

  const VideoCard({
    super.key,
    required this.video,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    this.showActions = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleSize = context.isMobile ? context.f(3.75) : context.f(3.2);
    final descSize = context.isMobile ? context.f(3.25) : context.f(2.8);
    final durationSize = context.isMobile ? context.f(3) : context.f(2.6);
    
    return Card(
      margin: EdgeInsets.only(bottom: context.h(2)),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(4)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.w(4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thumbnail - YouTube style (16:9 aspect ratio)
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(context.w(3)),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: 'https://img.youtube.com/vi/${video.videoId}/hqdefault.jpg',
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: Colors.grey[300],
                        child: Center(
                          child: Icon(
                            Icons.play_circle_outline,
                            size: context.isMobile ? context.icon(16) : context.icon(12),
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: Colors.grey[300],
                        child: Center(
                          child: Icon(
                            Icons.error_outline,
                            size: context.isMobile ? context.icon(12) : context.icon(10),
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Play button overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.all(context.w(3)),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: context.isMobile ? context.icon(8) : context.icon(6.5),
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Duration badge (bottom right)
                if (video.durationSeconds != null)
                  Positioned(
                    bottom: context.h(1),
                    right: context.w(2),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.w(1.5),
                        vertical: context.h(0.25),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(context.w(1)),
                      ),
                      child: Text(
                        _formatDuration(video.durationSeconds!),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: durationSize,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                
                // Actions menu (top right)
                if (showActions && (onEdit != null || onDelete != null))
                  Positioned(
                    top: context.h(0.5),
                    right: context.w(1),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: PopupMenuButton(
                        icon: Icon(
                          Icons.more_vert,
                          color: Colors.white,
                          size: context.icon(5),
                        ),
                        itemBuilder: (context) => [
                          if (onEdit != null)
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: context.icon(5)),
                                  SizedBox(width: context.w(2)),
                                  const Text('تعديل'),
                                ],
                              ),
                            ),
                          if (onDelete != null)
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete, size: context.icon(5), color: Colors.red),
                                  SizedBox(width: context.w(2)),
                                  const Text('حذف', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                        ],
                        onSelected: (value) {
                          if (value == 'edit' && onEdit != null) onEdit!();
                          if (value == 'delete' && onDelete != null) onDelete!();
                        },
                      ),
                    ),
                  ),
              ],
            ),
            
            // Title
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.w(3),
                context.h(1.5),
                context.w(3),
                context.h(0.5),
              ),
              child: Text(
                video.title,
                style: TextStyle(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            
            // Description (if exists)
            if (video.description.isNotEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  context.w(3),
                  0,
                  context.w(3),
                  context.h(0.5),
                ),
                child: Text(
                  video.description,
                  style: TextStyle(
                    fontSize: descSize,
                    color: Colors.grey[600],
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            
            // Bottom padding
            SizedBox(height: context.h(1.5)),
          ],
        ),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final remainingSeconds = duration.inSeconds % 60;
    
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }
  
}

