// ignore_for_file: use_super_parameters

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import '../../data/models/access_type.dart';

class AddPlaylistDialog extends StatefulWidget {
  final String teacherId;

  const AddPlaylistDialog({
    Key? key,
    required this.teacherId,
  }) : super(key: key);

  @override
  State<AddPlaylistDialog> createState() => _AddPlaylistDialogState();
}

class _AddPlaylistDialogState extends State<AddPlaylistDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  
  AccessType _selectedAccessType = AccessType.FREE_FOR_ALL;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  bool _isPriceRequired() {
    return _selectedAccessType == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED ||
           _selectedAccessType == AccessType.PAID_FOR_ALL;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'إضافة بلاي ليست جديدة',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  
                  // Title
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'العنوان *',
                      hintText: 'مثال: شرح الفصل الأول',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'العنوان مطلوب';
                      }
                      if (value.trim().length > 100) {
                        return 'العنوان يجب ألا يزيد عن 100 حرف';
                      }
                      return null;
                    },
                    maxLength: 100,
                  ),
                  const SizedBox(height: 16),
                  
                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'الوصف',
                      hintText: 'وصف البلاي ليست...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    maxLength: 500,
                    validator: (value) {
                      if (value != null && value.length > 500) {
                        return 'الوصف يجب ألا يزيد عن 500 حرف';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Access Type
                  DropdownButtonFormField<AccessType>(
                    initialValue: _selectedAccessType,
                    decoration: const InputDecoration(
                      labelText: 'نوع الوصول *',
                      border: OutlineInputBorder(),
                    ),
                    items: AccessType.values.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(_getAccessTypeLabel(type)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedAccessType = value!;
                        if (!_isPriceRequired()) {
                          _priceController.clear();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Price (conditional)
                  if (_isPriceRequired())
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'السعر (جنيه) *',
                        hintText: '0',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      validator: (value) {
                        if (_isPriceRequired()) {
                          if (value == null || value.trim().isEmpty) {
                            return 'السعر مطلوب';
                          }
                          final price = double.tryParse(value);
                          if (price == null || price <= 0) {
                            return 'السعر يجب أن يكون أكبر من صفر';
                          }
                        }
                        return null;
                      },
                    ),
                  
                  const SizedBox(height: 24),
                  
                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('إلغاء'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _handleSubmit,
                        child: const Text('إضافة'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getAccessTypeLabel(AccessType type) {
    switch (type) {
      case AccessType.FREE_FOR_ALL:
        return 'مجاني للجميع';
      case AccessType.FREE_FOR_ENROLLED:
        return 'مجاني للمشتركين فقط';
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        return 'مدفوع للضيوف - مجاني للمشتركين';
      case AccessType.PAID_FOR_ALL:
        return 'مدفوع للجميع';
    }
  }

  void _handleSubmit() {
    if (_formKey.currentState!.validate()) {
      final result = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'accessType': _selectedAccessType,
        'price': _isPriceRequired() ? double.parse(_priceController.text) : 0.0,
        'selectedGroupIds': <String>[],
      };
      Navigator.of(context).pop(result);
    }
  }
}

