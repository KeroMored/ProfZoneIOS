// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/group_model.dart';
import '../cubit/groups_cubit.dart';

class CreateGroupScreen extends StatefulWidget {
  final String teacherId;
  final GroupModel? group;

  const CreateGroupScreen({
    super.key,
    required this.teacherId,
    this.group,
  });

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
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

  bool _isLoading = false;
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          isEditing ? 'تعديل مجموعة' : 'إنشاء مجموعة جديدة',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Content Area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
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
                        filled: true,
                        fillColor: Colors.grey[50],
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
                        filled: true,
                        fillColor: Colors.grey[50],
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
                    const SizedBox(height: 24),
                    
                    // Time Picker with Wheels
                    _buildTimePicker(),
                    const SizedBox(height: 24),
                    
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
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      maxLines: 4,
                    ),
                    const SizedBox(height: 100), // مساحة للأزرار
                  ],
                ),
              ),
            ),
            
            // Bottom Buttons
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('إلغاء', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isEditing ? 'تحديث' : 'إنشاء',
                                style: const TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                  ],
                ),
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
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
        borderRadius: BorderRadius.circular(12),
        color: Colors.grey[50],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.access_time, color: Theme.of(context).primaryColor, size: 24),
              const SizedBox(width: 8),
              Text(
                'الوقت *',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const SizedBox(width: 20), // مساحة من اليمين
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
                const SizedBox(width: 12),
                // Period Picker (AM/PM)
                _buildPeriodPicker(),
                const SizedBox(width: 20), // مساحة من اليسار
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                _getFormattedTime(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1,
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
          height: 140,
          width: 70,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListWheelScrollView.useDelegate(
            itemExtent: 45,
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
                      fontSize: isSelected ? 28 : 20,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade500,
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
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }
  
  Widget _buildPeriodPicker() {
    return Column(
      children: [
        Container(
          height: 140,
          width: 70,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListWheelScrollView(
            itemExtent: 70,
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
                    fontSize: isSelected ? 28 : 20,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? Theme.of(context).primaryColor
                        : Colors.grey.shade500,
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
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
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

      if (!mounted) return;
      
      Navigator.pop(context, true);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEditing ? '✓ تم تحديث المجموعة بنجاح' : '✓ تم إنشاء المجموعة بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

