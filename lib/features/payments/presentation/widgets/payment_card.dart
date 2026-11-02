// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:intl/intl.dart';

import '../../data/models/payment_model.dart';

class PaymentCard extends StatelessWidget {
  final PaymentModel payment;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsPaid;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const PaymentCard({
    super.key,
    required this.payment,
    this.onTap,
    this.onMarkAsPaid,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: context.h(1.5)),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(4)),
        side: BorderSide(
          color: payment.isOverdue ? Colors.red[200]! : Colors.grey[200]!,
          width: payment.isOverdue ? 2 : 1,
        ),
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
                  Container(
                    padding: EdgeInsets.all(context.w(2.5)),
                    decoration: BoxDecoration(
                      color: _getStatusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(context.w(3)),
                    ),
                    child: Icon(
                      _getStatusIcon(),
                      color: _getStatusColor(),
                      size: context.icon(6),
                    ),
                  ),
                  SizedBox(width: context.w(3)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payment.title,
                          style: TextStyle(
                            fontSize: context.f(4),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: context.h(0.5)),
                        Text(
                          payment.studentName,
                          style: TextStyle(
                            fontSize: context.f(3.5),
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(2.5),
                      vertical: context.h(0.625),
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(),
                      borderRadius: BorderRadius.circular(context.w(2)),
                    ),
                    child: Text(
                      payment.status.name.toUpperCase(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.f(2.75),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.h(1.5)),
              const Divider(height: 1),
              SizedBox(height: context.h(1.5)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount',
                        style: TextStyle(
                          fontSize: context.f(3),
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: context.h(0.5)),
                      Text(
                        'EGP ${payment.finalAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: context.f(4.5),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        payment.isPaid ? 'Paid Date' : 'Due Date',
                        style: TextStyle(
                          fontSize: context.f(3),
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: context.h(0.5)),
                      Text(
                        DateFormat('MMM dd, yyyy').format(
                          payment.isPaid ? payment.paidDate! : payment.dueDate,
                        ),
                        style: TextStyle(
                          fontSize: context.f(3.5),
                          fontWeight: FontWeight.w600,
                          color: payment.isOverdue ? Colors.red : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (payment.discount > 0) ...[
                SizedBox(height: context.h(1)),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(2),
                    vertical: context.h(0.5),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.purple[50],
                    borderRadius: BorderRadius.circular(context.w(1.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.discount,
                        size: context.icon(3.5),
                        color: Colors.purple[700],
                      ),
                      SizedBox(width: context.w(1)),
                      Text(
                        'Discount: EGP ${payment.discount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: context.f(3),
                          color: Colors.purple[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (payment.isPending && (onMarkAsPaid != null || onEdit != null || onDelete != null)) ...[
                SizedBox(height: context.h(1.5)),
                Row(
                  children: [
                    if (onMarkAsPaid != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onMarkAsPaid,
                          icon: Icon(Icons.check, size: context.icon(4)),
                          label: const Text('Mark Paid'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.green,
                            side: const BorderSide(color: Colors.green),
                          ),
                        ),
                      ),
                    if (onEdit != null) ...[
                      SizedBox(width: context.w(2)),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onEdit,
                          icon: Icon(Icons.edit, size: context.icon(4)),
                          label: const Text('Edit'),
                        ),
                      ),
                    ],
                    if (onDelete != null) ...[
                      SizedBox(width: context.w(2)),
                      IconButton(
                        onPressed: onDelete,
                        icon: Icon(Icons.delete, size: context.icon(5)),
                        color: Colors.red,
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor() {
    if (payment.isOverdue) return Colors.red;
    switch (payment.status) {
      case PaymentStatus.paid:
        return Colors.green;
      case PaymentStatus.pending:
        return Colors.orange;
      case PaymentStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon() {
    if (payment.isOverdue) return Icons.warning;
    switch (payment.status) {
      case PaymentStatus.paid:
        return Icons.check_circle;
      case PaymentStatus.pending:
        return Icons.schedule;
      case PaymentStatus.cancelled:
        return Icons.cancel;
    }
  }
}

