import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/empty_state_widget.dart';
import '../../../../shared/widgets/error_state_widget.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerPaymentCard;
import '../../data/models/payment_model.dart';
import '../cubit/payments_cubit.dart';
import '../cubit/payments_state.dart';
import '../widgets/payment_card.dart';
import '../widgets/payment_filter_bar.dart';
import 'create_payment_screen.dart';

class PaymentsListScreen extends StatefulWidget {
  final String teacherId;

  const PaymentsListScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<PaymentsListScreen> createState() => _PaymentsListScreenState();
}

class _PaymentsListScreenState extends State<PaymentsListScreen> {
  final _cubit = getIt<PaymentsCubit>();
  final _scrollController = ScrollController();
  PaymentStatus? _selectedStatus;
  String? _selectedStudentId;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadPayments();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_isBottom && !_isLoadingMore) {
      _loadMorePayments();
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  void _loadPayments() {
    _cubit.loadPayments(
      teacherId: widget.teacherId,
      status: _selectedStatus,
      studentId: _selectedStudentId,
    );
  }

  void _loadMorePayments() {
    setState(() => _isLoadingMore = true);
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() => _isLoadingMore = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payments'),
          actions: [
            IconButton(
              onPressed: () => _navigateToPaymentTypes(context),
              icon: const Icon(Icons.category),
              tooltip: 'Payment Types',
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async => _loadPayments(),
          child: Column(
            children: [
              PaymentFilterBar(
                selectedStatus: _selectedStatus,
                onStatusChanged: (status) {
                  setState(() => _selectedStatus = status);
                  _loadPayments();
                },
              ),
              Expanded(
                child: BlocConsumer<PaymentsCubit, PaymentsState>(
                  listener: (context, state) {
                    if (state is PaymentsError) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.red,
                        ),
                      );
                    } else if (state is PaymentCreated) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Payment created successfully'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else if (state is PaymentMarkedAsPaid) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Payment marked as paid'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else if (state is PaymentDeleted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Payment deleted'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                  },
                  builder: (context, state) {
                    if (state is PaymentsLoading && !_isLoadingMore) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: List.generate(
                            5,
                            (index) => Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: ShimmerPaymentCard(),
                            ),
                          ),
                        ),
                      );
                    }

                    if (state is PaymentsError) {
                      return ErrorStateWidget(
                        message: state.message,
                        onRetry: _loadPayments,
                      );
                    }

                    if (state is PaymentsLoaded) {
                      if (state.payments.isEmpty) {
                        return EmptyStateWidget(
                          icon: Icons.payment_outlined,
                          title: 'No payments yet',
                          message: 'Create your first payment',
                          actionLabel: 'Create Payment',
                          onAction: () => _createPayment(context),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: state.payments.length + (_isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.payments.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }
                          
                          final payment = state.payments[index];
                          return PaymentCard(
                            payment: payment,
                            onTap: () => _showPaymentDetails(context, payment),
                            onMarkAsPaid: () => _markAsPaid(payment),
                            onEdit: () => _editPayment(context, payment),
                            onDelete: () => _deletePayment(payment),
                          );
                        },
                      );
                    }

                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _createPayment(context),
          icon: const Icon(Icons.add),
          label: const Text('New Payment'),
          backgroundColor: AppColors.primary,
        ),
      ),
    );
  }

  void _createPayment(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => CreatePaymentScreen(
        teacherId: widget.teacherId,
        onPaymentCreated: _loadPayments,
      ),
    );
  }

  void _editPayment(BuildContext context, PaymentModel payment) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => CreatePaymentScreen(
        teacherId: widget.teacherId,
        payment: payment,
        onPaymentCreated: _loadPayments,
      ),
    );
  }

  void _showPaymentDetails(BuildContext context, PaymentModel payment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(payment.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Student', payment.studentName),
              _buildDetailRow('Code', payment.studentCode),
              if (payment.groupName != null)
                _buildDetailRow('Group', payment.groupName!),
              const Divider(),
              _buildDetailRow('Type', payment.paymentTypeName),
              _buildDetailRow('Amount', 'EGP ${payment.amount.toStringAsFixed(2)}'),
              if (payment.discount > 0)
                _buildDetailRow(
                  'Discount',
                  'EGP ${payment.discount.toStringAsFixed(2)}',
                ),
              _buildDetailRow(
                'Final Amount',
                'EGP ${payment.finalAmount.toStringAsFixed(2)}',
              ),
              const Divider(),
              _buildDetailRow('Status', payment.status.name.toUpperCase()),
              _buildDetailRow(
                'Due Date',
                '${payment.dueDate.day}/${payment.dueDate.month}/${payment.dueDate.year}',
              ),
              if (payment.paidDate != null)
                _buildDetailRow(
                  'Paid Date',
                  '${payment.paidDate!.day}/${payment.paidDate!.month}/${payment.paidDate!.year}',
                ),
              if (payment.notes != null) ...[
                const Divider(),
                _buildDetailRow('Notes', payment.notes!),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _markAsPaid(PaymentModel payment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Paid'),
        content: Text('Mark payment for ${payment.studentName} as paid?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _cubit.markAsPaid(payment.id, widget.teacherId);
            },
            child: const Text('Mark as Paid'),
          ),
        ],
      ),
    );
  }

  void _deletePayment(PaymentModel payment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Payment'),
        content: const Text('Are you sure? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _cubit.deletePayment(payment.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _navigateToPaymentTypes(BuildContext context) {
    Navigator.of(context).pushNamed(
      '/payment-types',
      arguments: widget.teacherId,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cubit.close();
    super.dispose();
  }
}

