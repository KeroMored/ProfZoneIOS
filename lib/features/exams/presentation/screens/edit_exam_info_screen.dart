import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../widgets/exam_section_card.dart';
import '../../../groups/data/models/group_model.dart';
import '../../../groups/presentation/cubit/groups_cubit.dart';
import '../../../groups/presentation/cubit/groups_state.dart';
import '../../data/models/exam_model.dart';
import '../cubit/exams_cubit.dart';
import '../cubit/exams_state.dart';

class EditExamInfoScreen extends StatefulWidget {
  final ExamModel exam;

  const EditExamInfoScreen({
    super.key,
    required this.exam,
  });

  @override
  State<EditExamInfoScreen> createState() => _EditExamInfoScreenState();
}

class _EditExamInfoScreenState extends State<EditExamInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;

  late bool _hasSchedule;
  DateTime? _examDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  List<String> _selectedGroupIds = [];
  List<String> _selectedGroupNames = [];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.exam.title);
    _hasSchedule = widget.exam.hasSchedule;
    _examDate = widget.exam.examDate;

    if (widget.exam.startTime != null) {
      _startTime = TimeOfDay.fromDateTime(widget.exam.startTime!);
    }
    if (widget.exam.endTime != null) {
      _endTime = TimeOfDay.fromDateTime(widget.exam.endTime!);
    }

    _selectedGroupIds = List.from(widget.exam.targetGroupIds);
    _selectedGroupNames = List.from(widget.exam.targetGroupNames);

    // Load teacher's groups
    context.read<GroupsCubit>().loadGroups(
          teacherId: widget.exam.teacherId,
          status: GroupStatus.active,
        );
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedGroupIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب اختيار مجموعة واحدة على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_hasSchedule && (_startTime != null && _endTime != null)) {
      final start =
          Duration(hours: _startTime!.hour, minutes: _startTime!.minute);
      final end = Duration(hours: _endTime!.hour, minutes: _endTime!.minute);

      if (end <= start) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('وقت الانتهاء يجب أن يكون بعد وقت البدء'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    final updatedExam = widget.exam.copyWith(
      title: _titleController.text.trim(),
      targetGroupIds: _selectedGroupIds,
      targetGroupNames: _selectedGroupNames,
      hasSchedule: _hasSchedule,
      examDate: _examDate,
      startTime: _startTime != null
          ? DateTime(2000, 1, 1, _startTime!.hour, _startTime!.minute)
          : null,
      endTime: _endTime != null
          ? DateTime(2000, 1, 1, _endTime!.hour, _endTime!.minute)
          : null,
      updatedAt: DateTime.now(),
    );

    context.read<ExamsCubit>().updateExam(updatedExam);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        toolbarHeight: context.h(7.5),        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        elevation: 0,
        title: Text(
          'تعديل معلومات الامتحان',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontSize: 17,
            letterSpacing: 0,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: _saveChanges,
            icon: Icon(Icons.check_rounded, size: context.isMobile ? context.icon(5.5) : context.icon(5)),
            label: Text('حفظ', style: TextStyle(fontSize: context.isMobile ? context.f(4) : context.f(3.5))),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: EdgeInsets.symmetric(horizontal: context.w(4)),
            ),
          ),
        ],
      ),
      body: BlocConsumer<ExamsCubit, ExamsState>(
        listener: (context, state) {
          if (state is ExamUpdated) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم تحديث معلومات الامتحان بنجاح'),
                backgroundColor: Colors.green,
              ),
            );
            context.pop(true); // Return true to trigger refresh
          } else if (state is ExamsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is ExamUpdating;

          return Stack(
            children: [
              Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSectionCard(
                      title: 'معلومات أساسية',
                      icon: Icons.info_outline_rounded,
                      children: [
                        _buildTitleField(),
                        const SizedBox(height: 16),
                        _buildScheduleSwitch(),
                        if (_hasSchedule) ...[
                          const SizedBox(height: 16),
                          _buildScheduleFields(),
                        ],
                        const SizedBox(height: 16),
                        _buildGroupsSelector(),
                      ],
                    ),
                  ],
                ),
              ),
              if (isLoading)
                Container(
                  color: Colors.black.withValues(alpha: 0.3),
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return ExamSectionCard(title: title, icon: icon, children: children);
  }

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      decoration: InputDecoration(
        labelText: 'اسم الامتحان *',
        hintText: 'مثال: امتحان الفصل الأول - فيزياء',
        prefixIcon: const Icon(Icons.title_rounded),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'يرجى إدخال اسم الامتحان';
        }
        return null;
      },
    );
  }

  Widget _buildScheduleSwitch() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.schedule_rounded,
            color: AppColors.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تحديد موعد محدد',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0,
                  ),
                ),
                Text(
                  _hasSchedule
                      ? 'الامتحان سيظهر في الوقت المحدد فقط'
                      : 'الامتحان سيكون متاحاً دائماً',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _hasSchedule,
            onChanged: (value) {
              setState(() => _hasSchedule = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleFields() {
    return Column(
      children: [
        // Date Picker
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_rounded, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _examDate != null
                        ? DateFormat('EEEE، dd MMMM yyyy', 'ar')
                            .format(_examDate!)
                        : 'اختر تاريخ الامتحان',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          _examDate != null ? FontWeight.w600 : FontWeight.normal,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                if (_examDate != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => setState(() => _examDate = null),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Time Range
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _pickStartTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _startTime != null ? _startTime!.format(context) : 'من',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: _startTime != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: _pickEndTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _endTime != null ? _endTime!.format(context) : 'إلى',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                _endTime != null ? FontWeight.w600 : FontWeight.normal,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGroupsSelector() {
    return BlocBuilder<GroupsCubit, GroupsState>(
      builder: (context, state) {
        if (state is GroupsLoaded) {
          final groups =
              state.groups.where((g) => g.isActive && !g.isArchived).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'المجموعات المستهدفة *',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 12),
              if (_selectedGroupIds.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange, size: 20),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'اختر مجموعة واحدة على الأقل',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.orange,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              // Select All / Deselect All buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedGroupIds.clear();
                          _selectedGroupNames.clear();
                          for (final group in groups) {
                            _selectedGroupIds.add(group.id);
                            _selectedGroupNames.add(group.name);
                          }
                        });
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('اختيار الكل'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        textStyle: const TextStyle(
                          fontFamily: 'Zain',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedGroupIds.clear();
                          _selectedGroupNames.clear();
                        });
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('إلغاء الكل'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        textStyle: const TextStyle(
                          fontFamily: 'Zain',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: groups.map((group) {
                  final isSelected = _selectedGroupIds.contains(group.id);
                  return FilterChip(
                    label: Text(group.name),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedGroupIds.add(group.id);
                          _selectedGroupNames.add(group.name);
                        } else {
                          _selectedGroupIds.remove(group.id);
                          _selectedGroupNames.remove(group.name);
                        }
                      });
                    },
                    showCheckmark: false,
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primary.withValues(alpha: 0.07),
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.35)
                          : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: 0,
                    ),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
            ],
          );
        }

        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() => _examDate = picked);
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() => _endTime = picked);
    }
  }
}

