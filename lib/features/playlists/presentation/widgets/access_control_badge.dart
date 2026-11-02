import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/access_type.dart';

class AccessControlBadge extends StatelessWidget {
  final AccessType accessType;
  final double? price;
  final bool isLocked;

  const AccessControlBadge({
    super.key,
    required this.accessType,
    this.price,
    this.isLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(3), vertical: context.h(0.75)),
      decoration: BoxDecoration(
        color: _getBackgroundColor().withValues(alpha: 0.1),
        border: Border.all(color: _getBackgroundColor(), width: context.w(0.375)),
        borderRadius: BorderRadius.circular(context.w(4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLocked ? Icons.lock : _getIcon(),
            size: context.icon(3.5),
            color: _getBackgroundColor(),
          ),
          SizedBox(width: context.w(1)),
          Text(
            _getLabel(),
            style: TextStyle(
              fontSize: context.f(3),
              fontWeight: FontWeight.bold,
              color: _getBackgroundColor(),
            ),
          ),
        ],
      ),
    );
  }

  Color _getBackgroundColor() {
    if (isLocked) return Colors.red;
    switch (accessType) {
      case AccessType.FREE_FOR_ALL:
        return Colors.green;
      case AccessType.FREE_FOR_ENROLLED:
        return Colors.blue;
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        return Colors.orange;
      case AccessType.PAID_FOR_ALL:
        return Colors.purple;
    }
  }

  IconData _getIcon() {
    switch (accessType) {
      case AccessType.FREE_FOR_ALL:
        return Icons.public;
      case AccessType.FREE_FOR_ENROLLED:
        return Icons.group;
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        return Icons.monetization_on;
      case AccessType.PAID_FOR_ALL:
        return Icons.attach_money;
    }
  }

  String _getLabel() {
    if (isLocked && price != null) {
      return '${price!.toStringAsFixed(0)} ج.م';
    }
    return accessType.displayName;
  }
}
