// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/group_model.dart';
import '../cubit/groups_cubit.dart';

class CreateGroupDialog extends StatefulWidget {
  final String teacherId;
  final GroupModel? group;

  const CreateGroupDialog({
    super.key,
    required this.teacherId,
    this.group,
  });

  @override
  State<CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<CreateGroupDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _notesController;

  // القيم المختارة
  String? _selectedGrade;
  String? _selectedDay;
  int _selectedHour = 12;
  int _selectedMinute = 0;
  String _selectedPeriod = 'م'; // ص أو م

  // الخيارات
  final List<String> _grades = [
    'الصف الأول الابتدائي',
    'الصف الثاني الابتدائي',
    'الصف الثالث الابتدائي',
    'الصف الرابع الابتدائي',
    'الصف الخامس الابتدائي',
    'الصف السادس الابتدائي',
    'الصف الأول الإعدادي',
    'الصف الثاني الإعدادي',
    'الصف الثالث الإعدادي',
    'الصف الأول الثانوي',
    'الصف الثاني الثانوي',
    'الصف الثالث الثانوي',
  ];

  final List<String> _days = [
    'السبت',
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];

  bool get isEditing => widget.group != null;

  @override
  void initState() {
    super.initState();
    
    // التحقق من أن القيم المحفوظة موجودة في القوائم
    final grade = widget.group?.grade;
    if (grade != null && _grades.contains(grade)) {
      _selectedGrade = grade;
    }
    
    final day = widget.group?.dayOfWeek;
    if (day != null && _days.contains(day)) {
      _selectedDay = day;
    }
    
    // Parse existing time if editing
    if (widget.group?.time != null) {
      _parseTime(widget.group!.time);
    }
    
    _notesController = TextEditingController(text: widget.group?.description);
  }
  
  void _parseTime(String time) {
    try {
      // Parse time like "4:30 م" or "10:00 ص"
      final parts = time.split(' ');
      if (parts.length == 2) {
        final timeParts = parts[0].split(':');
        if (timeParts.length == 2) {
          _selectedHour = int.parse(timeParts[0]);
          _selectedMinute = int.parse(timeParts[1]);
          _selectedPeriod = parts[1];
        }
      }
    } catch (e) {
      // Default values if parsing fails
      _selectedHour = 12;
      _selectedMinute = 0;
      _selectedPeriod = 'م';
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
          maxWidth: 500,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isEditing ? Icons.edit : Icons.add_circle,
                    color: Theme.of(context).primaryColor,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEditing ? 'تعديل مجموعة' : 'إنشاء مجموعة جديدة',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Grade Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedGrade,
                        decoration: InputDecoration(
                          labelText: 'الصف *',
                          prefixIcon: const Icon(Icons.school),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        items: _grades.map((grade) {
                          return DropdownMenuItem(
                            value: grade,
                            child: Text(grade),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedGrade = value;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'من فضلك اختر الصف';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      // Day Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedDay,
                        decoration: InputDecoration(
                          labelText: 'اليوم *',
                          prefixIcon: const Icon(Icons.calendar_today),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        items: _days.map((day) {
                          return DropdownMenuItem(
                            value: day,
                            child: Text(day),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedDay = value;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'من فضلك اختر اليوم';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      // Time Picker with Wheels
                      _buildTimePicker(),
                      const SizedBox(height: 16),
                      // Notes Field
                      TextFormField(
                        controller: _notesController,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات (اختياري)',
                          hintText: 'أي ملاحظات إضافية',
                          prefixIcon: const Icon(Icons.note),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Footer Buttons
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(isEditing ? 'تحديث' : 'إنشاء'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTimePicker() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.access_time, color: Colors.grey.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                'الوقت *',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Hour Picker
              _buildWheelPicker(
                value: _selectedHour,
                minValue: 1,
                maxValue: 12,
                onChanged: (value) {
                  setState(() {
                    _selectedHour = value;
                  });
                },
                label: 'ساعة',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
              // Minute Picker
              _buildWheelPicker(
                value: _selectedMinute,
                minValue: 0,
                maxValue: 59,
                onChanged: (value) {
                  setState(() {
                    _selectedMinute = value;
                  });
                },
                label: 'دقيقة',
                showLeadingZero: true,
              ),
              const SizedBox(width: 16),
              // Period Picker (AM/PM)
              _buildPeriodPicker(),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getFormattedTime(),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildWheelPicker({
    required int value,
    required int minValue,
    required int maxValue,
    required ValueChanged<int> onChanged,
    required String label,
    bool showLeadingZero = false,
  }) {
    return Column(
      children: [
        Container(
          height: 120,
          width: 70,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ListWheelScrollView.useDelegate(
            itemExtent: 40,
            diameterRatio: 1.5,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) {
              onChanged(minValue + index);
            },
            controller: FixedExtentScrollController(
              initialItem: value - minValue,
            ),
            childDelegate: ListWheelChildBuilderDelegate(
              builder: (context, index) {
                final itemValue = minValue + index;
                final isSelected = itemValue == value;
                
                return Center(
                  child: Text(
                    showLeadingZero && itemValue < 10
                        ? '0$itemValue'
                        : '$itemValue',
                    style: TextStyle(
                      fontSize: isSelected ? 24 : 18,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade600,
                    ),
                  ),
                );
              },
              childCount: maxValue - minValue + 1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
  
  Widget _buildPeriodPicker() {
    return Column(
      children: [
        Container(
          height: 120,
          width: 60,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ListWheelScrollView(
            itemExtent: 60,
            diameterRatio: 1.5,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) {
              setState(() {
                _selectedPeriod = index == 0 ? 'ص' : 'م';
              });
            },
            controller: FixedExtentScrollController(
              initialItem: _selectedPeriod == 'ص' ? 0 : 1,
            ),
            children: ['ص', 'م'].map((period) {
              final isSelected = period == _selectedPeriod;
              return Center(
                child: Text(
                  period,
                  style: TextStyle(
                    fontSize: isSelected ? 24 : 18,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? Theme.of(context).primaryColor
                        : Colors.grey.shade600,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'الفترة',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
  
  String _getFormattedTime() {
    final hour = _selectedHour.toString();
    final minute = _selectedMinute < 10 ? '0$_selectedMinute' : _selectedMinute.toString();
    return '$hour:$minute $_selectedPeriod';
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    final grade = _selectedGrade!;
    final day = _selectedDay!;
    final time = _getFormattedTime();
    final notes = _notesController.text.trim();

    // إنشاء اسم المجموعة تلقائياً (للعرض فقط)
    final groupName = grade; // فقط اسم الصف

    if (isEditing) {
      context.read<GroupsCubit>().updateGroup(
        widget.group!.id,
        {
          'name': groupName,
          'grade': grade,
          'dayOfWeek': day,
          'time': time,
          'description': notes.isEmpty ? null : notes,
        },
      );
    } else {
      // Send all fields separately
      context.read<GroupsCubit>().createGroupWithDetails(
            teacherId: widget.teacherId,
            name: groupName,
            grade: grade,
            dayOfWeek: day,
            time: time,
            description: notes.isEmpty ? null : notes,
          );
    }

    Navigator.pop(context);
  }
}

