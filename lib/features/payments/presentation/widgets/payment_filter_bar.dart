import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../data/models/payment_model.dart';

class PaymentFilterBar extends StatelessWidget {
  final PaymentStatus? selectedStatus;
  final Function(PaymentStatus?) onStatusChanged;

  const PaymentFilterBar({
    super.key,
    this.selectedStatus,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: context.h(7.5),
      padding: EdgeInsets.symmetric(vertical: context.h(1)),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: context.w(4)),
        children: [
          _buildFilterChip(
            context,
            'All',
            null,
            selectedStatus == null,
          ),
          SizedBox(width: context.w(2)),
          _buildFilterChip(
            context,
            'Paid',
            PaymentStatus.paid,
            selectedStatus == PaymentStatus.paid,
          ),
          SizedBox(width: context.w(2)),
          _buildFilterChip(
            context,
            'Pending',
            PaymentStatus.pending,
            selectedStatus == PaymentStatus.pending,
          ),
          SizedBox(width: context.w(2)),
          _buildFilterChip(
            context,
            'Cancelled',
            PaymentStatus.cancelled,
            selectedStatus == PaymentStatus.cancelled,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    String label,
    PaymentStatus? status,
    bool isSelected,
  ) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        onStatusChanged(selected ? status : null);
      },
      backgroundColor: Colors.grey[100],
      selectedColor: _getStatusColor(status),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Color _getStatusColor(PaymentStatus? status) {
    if (status == null) return Colors.blue;
    switch (status) {
      case PaymentStatus.paid:
        return Colors.green;
      case PaymentStatus.pending:
        return Colors.orange;
      case PaymentStatus.cancelled:
        return Colors.grey;
    }
  }
}
