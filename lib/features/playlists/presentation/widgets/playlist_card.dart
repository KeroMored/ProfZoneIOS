import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/playlist_model.dart';
import 'access_control_badge.dart';

class PlaylistCard extends StatelessWidget {
  final PlaylistModel playlist;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isLocked;

  const PlaylistCard({
    super.key,
    required this.playlist,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    this.isLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleSize = context.isMobile ? context.f(4) : context.f(3.5);
    final descSize = context.isMobile ? context.f(3.5) : context.f(3);
    final countSize = context.isMobile ? context.f(3.25) : context.f(2.8);
    
    return Card(
      margin: EdgeInsets.only(bottom: context.h(2)),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(4)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.w(4)),
        child: Padding(
          padding: EdgeInsets.all(context.w(4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      playlist.title,
                      style: TextStyle(
                        fontSize: titleSize,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onEdit != null || onDelete != null)
                    PopupMenuButton(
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
                ],
              ),
              if (playlist.description.isNotEmpty) ...[
                SizedBox(height: context.h(1)),
                Text(
                  playlist.description,
                  style: TextStyle(
                    fontSize: descSize,
                    color: Colors.grey[600],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              SizedBox(height: context.h(1.5)),
              Row(
                children: [
                  AccessControlBadge(
                    accessType: playlist.accessType,
                    price: playlist.price,
                    isLocked: isLocked,
                  ),
                  const Spacer(),
                  Icon(Icons.video_library, size: context.icon(4), color: Colors.grey[600]),
                  SizedBox(width: context.w(1)),
                  Text(
                    '${playlist.videoCount} فيديو',
                    style: TextStyle(fontSize: countSize, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

