// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../data/models/payment_model.dart';
import '../../data/models/payment_type_model.dart';
import '../cubit/payments_cubit.dart';
import '../cubit/payments_state.dart';

class CreatePaymentScreen extends StatefulWidget {
  final String teacherId;
  final PaymentModel? payment;
  final VoidCallback onPaymentCreated;

  const CreatePaymentScreen({
    super.key,
    required this.teacherId,
    this.payment,
    required this.onPaymentCreated,
  });

  @override
  State<CreatePaymentScreen> createState() => _CreatePaymentScreenState();
}

class _CreatePaymentScreenState extends State<CreatePaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cubit = getIt<PaymentsCubit>();

  String _title = '';
  String _studentId = '';
  String _studentName = '';
  String _studentCode = '';
  String? _groupId;
  String? _groupName;
  String? _sessionId;
  String _paymentTypeId = '';
  String _paymentTypeName = '';
  double _amount = 0.0;
  double _discount = 0.0;
  DateTime _dueDate = DateTime.now();
  String? _notes;

  bool _isLoading = false;
  List<PaymentTypeModel> _paymentTypes = [];

  @override
  void initState() {
    super.initState();
    _loadPaymentTypes();
    _initializeFromPayment();
  }

  void _initializeFromPayment() {
    if (widget.payment != null) {
      final payment = widget.payment!;
      _title = payment.title;
      _studentId = payment.studentId;
      _studentName = payment.studentName;
      _studentCode = payment.studentCode;
      _groupId = payment.groupId;
      _groupName = payment.groupName;
      _sessionId = payment.sessionId;
      _paymentTypeId = payment.paymentTypeId;
      _paymentTypeName = payment.paymentTypeName;
      _amount = payment.amount;
      _discount = payment.discount;
      _dueDate = payment.dueDate;
      _notes = payment.notes;
    }
  }

  void _loadPaymentTypes() {
    _cubit.loadPaymentTypes(widget.teacherId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: BlocConsumer<PaymentsCubit, PaymentsState>(
            listener: (context, state) {
              if (state is PaymentTypesLoaded) {
                setState(() => _paymentTypes = state.paymentTypes);
              } else if (state is PaymentCreated) {
                widget.onPaymentCreated();
                Navigator.of(context).pop();
              } else if (state is PaymentUpdated) {
                widget.onPaymentCreated();
                Navigator.of(context).pop();
              } else if (state is PaymentsError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.red,
                  ),
                );
                setState(() => _isLoading = false);
              }
            },
            builder: (context, state) {
              return Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.payment,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.payment != null
                                      ? 'Edit Payment'
                                      : 'Create Payment',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                Text(
                                  'Add payment details',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: Colors.grey[600],
                                      ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        initialValue: _title,
                        decoration: InputDecoration(
                          labelText: 'Title',
                          hintText: 'Enter payment title',
                          prefixIcon: const Icon(Icons.title),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter title';
                          }
                          return null;
                        },
                        onSaved: (value) => _title = value!,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _paymentTypeId.isEmpty ? null : _paymentTypeId,
                        decoration: InputDecoration(
                          labelText: 'Payment Type',
                          prefixIcon: const Icon(Icons.category),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: _paymentTypes
                            .map((type) => DropdownMenuItem(
                                  value: type.id,
                                  child: Text(type.name),
                                ))
                            .toList(),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please select payment type';
                          }
                          return null;
                        },
                        onChanged: (value) {
                          setState(() {
                            _paymentTypeId = value!;
                            final type = _paymentTypes
                                .firstWhere((t) => t.id == value);
                            _paymentTypeName = type.name;
                            _amount = type.defaultAmount;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _studentName,
                        decoration: InputDecoration(
                          labelText: 'Student Name',
                          hintText: 'Enter student name',
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter student name';
                          }
                          return null;
                        },
                        onSaved: (value) => _studentName = value!,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: _studentId,
                              decoration: InputDecoration(
                                labelText: 'Student ID',
                                prefixIcon: const Icon(Icons.badge),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                              onSaved: (value) => _studentId = value!,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              initialValue: _studentCode,
                              decoration: InputDecoration(
                                labelText: 'Student Code',
                                prefixIcon: const Icon(Icons.numbers),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                              onSaved: (value) => _studentCode = value!,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: _amount.toString(),
                              decoration: InputDecoration(
                                labelText: 'Amount',
                                prefixIcon: const Icon(Icons.attach_money),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                              onSaved: (value) => _amount = double.parse(value!),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              initialValue: _discount.toString(),
                              decoration: InputDecoration(
                                labelText: 'Discount',
                                prefixIcon: const Icon(Icons.discount),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value != null && value.isNotEmpty) {
                                  if (double.tryParse(value) == null) {
                                    return 'Invalid number';
                                  }
                                }
                                return null;
                              },
                              onSaved: (value) =>
                                  _discount = double.tryParse(value ?? '0') ?? 0.0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _dueDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() => _dueDate = date);
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Due Date',
                            prefixIcon: const Icon(Icons.calendar_today),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            '${_dueDate.day}/${_dueDate.month}/${_dueDate.year}',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _notes,
                        decoration: InputDecoration(
                          labelText: 'Notes (Optional)',
                          hintText: 'Add any notes',
                          prefixIcon: const Icon(Icons.note),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        maxLines: 3,
                        onSaved: (value) => _notes = value,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _savePayment,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(
                                  widget.payment != null
                                      ? 'Update Payment'
                                      : 'Create Payment',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _savePayment() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isLoading = true);

      if (widget.payment != null) {
        final updated = widget.payment!.copyWith(
          title: _title,
          amount: _amount,
          discount: _discount,
          finalAmount: _amount - _discount,
          dueDate: _dueDate,
          notes: _notes,
          updatedAt: DateTime.now(),
        );
        _cubit.updatePayment(updated);
      } else {
        _cubit.createPayment(
          teacherId: widget.teacherId,
          studentId: _studentId,
          studentName: _studentName,
          studentCode: _studentCode,
          groupId: _groupId,
          groupName: _groupName,
          sessionId: _sessionId,
          paymentTypeId: _paymentTypeId,
          paymentTypeName: _paymentTypeName,
          title: _title,
          amount: _amount,
          discount: _discount,
          dueDate: _dueDate,
          notes: _notes,
        );
      }
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }
}

