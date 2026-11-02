import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

class SyncIndicatorWidget extends StatelessWidget {
  final int unsyncedCount;
  final VoidCallback onSyncPressed;

  const SyncIndicatorWidget({
    super.key,
    required this.unsyncedCount,
    required this.onSyncPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (unsyncedCount == 0) {
      return IconButton(
        onPressed: onSyncPressed,
        icon: Icon(Icons.cloud_done, size: context.icon(6)),
        tooltip: 'All synced',
      );
    }

    return Stack(
      children: [
        IconButton(
          onPressed: onSyncPressed,
          icon: Icon(Icons.cloud_upload, size: context.icon(6)),
          tooltip: 'Tap to sync',
        ),
        Positioned(
          right: context.w(1.5),
          top: context.h(0.75),
          child: Container(
            padding: EdgeInsets.all(context.w(1)),
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            constraints: BoxConstraints(
              minWidth: context.w(4),
              minHeight: context.w(4),
            ),
            child: Text(
              unsyncedCount > 99 ? '99+' : unsyncedCount.toString(),
              style: TextStyle(
                color: Colors.white,
                fontSize: context.f(2.5),
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
