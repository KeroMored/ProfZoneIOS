// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerCard;
import '../../data/models/payment_type_model.dart';
import '../cubit/payments_cubit.dart';
import '../cubit/payments_state.dart';

class PaymentTypesScreen extends StatefulWidget {
  final String teacherId;

  const PaymentTypesScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<PaymentTypesScreen> createState() => _PaymentTypesScreenState();
}

class _PaymentTypesScreenState extends State<PaymentTypesScreen> {
  final _cubit = getIt<PaymentsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadPaymentTypes(widget.teacherId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payment Types'),
        ),
        body: BlocConsumer<PaymentsCubit, PaymentsState>(
          listener: (context, state) {
            if (state is PaymentsError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is PaymentTypeCreated) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment type created'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is PaymentsLoading) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(
                    4,
                    (index) => Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: ShimmerCard(),
                    ),
                  ),
                ),
              );
            }

            if (state is PaymentTypesLoaded) {
              if (state.paymentTypes.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No payment types yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create your first payment type',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.paymentTypes.length,
                itemBuilder: (context, index) {
                  final type = state.paymentTypes[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey[200]!),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.category,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(
                        type.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (type.description != null) ...[
                            const SizedBox(height: 4),
                            Text(type.description!),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Default: EGP ${type.defaultAmount.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => _editType(type),
                            icon: const Icon(Icons.edit, size: 20),
                          ),
                          IconButton(
                            onPressed: () => _deleteType(type),
                            icon: const Icon(Icons.delete, size: 20),
                            color: Colors.red,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _createType,
          icon: const Icon(Icons.add),
          label: const Text('New Type'),
          backgroundColor: AppColors.primary,
        ),
      ),
    );
  }

  void _createType() {
    _showTypeDialog();
  }

  void _editType(PaymentTypeModel type) {
    _showTypeDialog(type: type);
  }

  void _deleteType(PaymentTypeModel type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Payment Type'),
        content: Text('Delete "${type.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _cubit.deletePaymentType(type.id);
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

  void _showTypeDialog({PaymentTypeModel? type}) {
    final nameController = TextEditingController(text: type?.name);
    final descController = TextEditingController(text: type?.description);
    final amountController = TextEditingController(
      text: type?.defaultAmount.toString() ?? '0',
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(type != null ? 'Edit Payment Type' : 'New Payment Type'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'e.g., Monthly Subscription',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amountController,
                  decoration: const InputDecoration(
                    labelText: 'Default Amount',
                    prefixText: 'EGP ',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter amount';
                    }
                    if (double.tryParse(value) == null) {
                      return 'Invalid number';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final name = nameController.text;
                final description = descController.text.isEmpty
                    ? null
                    : descController.text;
                final amount = double.parse(amountController.text);

                if (type != null) {
                  final updated = type.copyWith(
                    name: name,
                    description: description,
                    defaultAmount: amount,
                    updatedAt: DateTime.now(),
                  );
                  _cubit.updatePaymentType(updated);
                } else {
                  _cubit.createPaymentType(
                    teacherId: widget.teacherId,
                    name: name,
                    description: description,
                    defaultAmount: amount,
                  );
                }

                Navigator.of(context).pop();
              }
            },
            child: Text(type != null ? 'Update' : 'Create'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }
}

