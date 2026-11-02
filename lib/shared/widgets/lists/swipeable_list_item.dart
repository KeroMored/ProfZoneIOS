import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';

/// Swipeable list item with actions (edit, delete, etc.)
class SwipeableListItem extends StatefulWidget {
  final Widget child;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onArchive;
  final List<SwipeAction>? customActions;
  final double threshold;

  const SwipeableListItem({
    super.key,
    required this.child,
    this.onEdit,
    this.onDelete,
    this.onArchive,
    this.customActions,
    this.threshold = 0.3,
  });

  @override
  State<SwipeableListItem> createState() => _SwipeableListItemState();
}

class _SwipeableListItemState extends State<SwipeableListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _dragExtent = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<SwipeAction> get _actions {
    if (widget.customActions != null) {
      return widget.customActions!;
    }

    final actions = <SwipeAction>[];
    if (widget.onEdit != null) {
      actions.add(
        SwipeAction(
          icon: Icons.edit_rounded,
          color: AppColors.info,
          onPressed: widget.onEdit!,
          label: 'Edit',
        ),
      );
    }
    if (widget.onArchive != null) {
      actions.add(
        SwipeAction(
          icon: Icons.archive_rounded,
          color: AppColors.warning,
          onPressed: widget.onArchive!,
          label: 'Archive',
        ),
      );
    }
    if (widget.onDelete != null) {
      actions.add(
        SwipeAction(
          icon: Icons.delete_rounded,
          color: AppColors.error,
          onPressed: widget.onDelete!,
          label: 'Delete',
        ),
      );
    }
    return actions;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final delta = details.primaryDelta ?? 0;
    setState(() {
      _dragExtent += delta;
      _dragExtent = _dragExtent.clamp(
        -MediaQuery.of(context).size.width * 0.5,
        MediaQuery.of(context).size.width * 0.5,
      );
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final threshold = screenWidth * widget.threshold;

    if (_dragExtent.abs() > threshold) {
      // Execute action
      HapticFeedback.heavyImpact();
      final actionIndex = _dragExtent > 0
          ? 0
          : (_actions.length - 1).clamp(0, _actions.length - 1);
      _actions[actionIndex].onPressed();
    }

    // Reset position
    _controller.animateTo(1.0).then((_) {
      setState(() {
        _dragExtent = 0;
        _isDragging = false;
      });
      _controller.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragStart: (_) {
        setState(() => _isDragging = true);
        HapticFeedback.lightImpact();
      },
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      child: Stack(
        children: [
          // Background actions
          Positioned.fill(
            child: Container(
              margin: EdgeInsets.symmetric(vertical: context.spacing.xxs),
              child: Row(
                children: [
                  // Left actions
                  if (_dragExtent > 0)
                    Expanded(
                      child: Container(
                        color: _actions.first.color,
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.only(left: context.spacing.md),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _actions.first.icon,
                              color: Colors.white,
                              size: context.icon(6),
                            ),
                            SizedBox(height: context.spacing.xxs),
                            Text(
                              _actions.first.label,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: context.f(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Right actions
                  if (_dragExtent < 0 && _actions.isNotEmpty)
                    Expanded(
                      child: Container(
                        color: _actions.last.color,
                        alignment: Alignment.centerRight,
                        padding: EdgeInsets.only(right: context.spacing.md),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _actions.last.icon,
                              color: Colors.white,
                              size: context.icon(6),
                            ),
                            SizedBox(height: context.spacing.xxs),
                            Text(
                              _actions.last.label,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: context.f(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Foreground item
          AnimatedContainer(
            duration: _isDragging ? Duration.zero : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(_dragExtent, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// Swipe action definition
class SwipeAction {
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final String label;

  const SwipeAction({
    required this.icon,
    required this.color,
    required this.onPressed,
    required this.label,
  });
}
