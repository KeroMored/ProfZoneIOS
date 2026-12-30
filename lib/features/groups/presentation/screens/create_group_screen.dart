// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: context.h(7.5),
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'تعديل مجموعة' : 'مجموعة جديدة',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  context.w(4.5),
                  context.h(2),
                  context.w(4.5),
                  context.h(2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const TeacherSectionLabel('بيانات المجموعة'),
                    DropdownButtonFormField<String>(
                      value: _selectedGrade,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.textSecondary,
                      ),
                      decoration: _fieldDecoration(
                        label: 'الصف',
                        icon: Icons.school_outlined,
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
                    SizedBox(height: context.h(1.4)),
                    DropdownButtonFormField<String>(
                      value: _selectedDay,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.textSecondary,
                      ),
                      decoration: _fieldDecoration(
                        label: 'اليوم',
                        icon: Icons.calendar_today_rounded,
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
                    SizedBox(height: context.h(2.2)),
                    const TeacherSectionLabel('ميعاد الحصة'),
                    _buildTimePicker(),
                    SizedBox(height: context.h(2.2)),
                    const TeacherSectionLabel('ملاحظات'),
                    TextFormField(
                      controller: _notesController,
                      decoration: _fieldDecoration(
                        label: 'ملاحظات (اختياري)',
                        icon: Icons.notes_rounded,
                        hint: 'أي ملاحظات إضافية',
                      ),
                      maxLines: 3,
                    ),
                    SizedBox(height: context.h(2)),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                context.w(4.5),
                context.h(1.4),
                context.w(4.5),
                context.h(1.4),
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.divider),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: TeacherButton(
                        label: 'إلغاء',
                        style: TeacherButtonStyle.ghost,
                        onPressed:
                            _isLoading ? null : () => Navigator.pop(context),
                      ),
                    ),
                    SizedBox(width: context.w(3)),
                    Expanded(
                      child: TeacherButton(
                        label: isEditing ? 'تحديث' : 'إنشاء',
                        loading: _isLoading,
                        onPressed: _isLoading ? null : _handleSubmit,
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

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: EdgeInsets.symmetric(
        horizontal: context.w(3.5),
        vertical: context.h(1.8),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      labelStyle: const TextStyle(
        fontSize: 13.5,
        color: AppColors.textSecondary,
      ),
      floatingLabelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildTimePicker() {
    return TeacherSurfaceCard(
      rail: false,
      padding: EdgeInsets.fromLTRB(
        context.w(4),
        context.h(1.6),
        context.w(4),
        context.h(1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              const Text(
                'الوقت',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              TeacherInfoChip(
                icon: Icons.schedule_rounded,
                label: _getFormattedTime(),
                tone: TeacherTone.brand,
              ),
            ],
          ),
          SizedBox(height: context.h(1.6)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDisabled,
                    height: 1,
                  ),
                ),
              ),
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
              const SizedBox(width: 10),
              _buildPeriodPicker(),
            ],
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
          height: 112,
          width: 62,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: ListWheelScrollView.useDelegate(
            itemExtent: 36,
            diameterRatio: 1.6,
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
                      fontSize: isSelected ? 22 : 16,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textDisabled,
                      height: 1,
                    ),
                  ),
                );
              },
              childCount: maxValue - minValue + 1,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodPicker() {
    return Column(
      children: [
        Container(
          height: 112,
          width: 62,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: ListWheelScrollView(
            itemExtent: 56,
            diameterRatio: 1.6,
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
                    fontSize: isSelected ? 22 : 16,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textDisabled,
                    height: 1,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'الفترة',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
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

