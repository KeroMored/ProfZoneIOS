// ignore_for_file: prefer_final_fields

import 'dart:async';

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
import '../../data/models/exam_question_model.dart';
import '../cubit/exams_cubit.dart';
import '../cubit/exams_state.dart';
import '../widgets/question_preview_card.dart';

class CreateExamScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const CreateExamScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<CreateExamScreen> createState() => _CreateExamScreenState();
}

class _CreateExamScreenState extends State<CreateExamScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  
  bool _hasSchedule = false;
  DateTime? _examDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  
  List<String> _selectedGroupIds = [];
  List<String> _selectedGroupNames = [];
  List<ExamQuestionModel> _questions = [];
  
  Timer? _autoSaveTimer;
  bool _isSaving = false;
  DateTime? _lastSaved;

  @override
  void initState() {
    super.initState();
    // Load teacher's groups
    context.read<GroupsCubit>().loadGroups(
      teacherId: widget.teacherId,
      status: GroupStatus.active,
    );
    
    // Auto-save every 30 seconds
    _autoSaveTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _autoSaveDraft(),
    );
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _autoSaveDraft() async {
    if (_titleController.text.isEmpty) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final exam = _buildExamModel(ExamStatus.draft);
    await context.read<ExamsCubit>().saveDraft(exam);

    if (mounted) {
      setState(() {
        _isSaving = false;
        _lastSaved = DateTime.now();
      });
    }
  }

  ExamModel _buildExamModel(ExamStatus status) {
    return ExamModel.create(
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      title: _titleController.text.trim(),
      targetGroupIds: _selectedGroupIds,
      targetGroupNames: _selectedGroupNames,
      hasSchedule: _hasSchedule,
      startTime: _startTime != null
          ? DateTime(2000, 1, 1, _startTime!.hour, _startTime!.minute)
          : null,
      endTime: _endTime != null
          ? DateTime(2000, 1, 1, _endTime!.hour, _endTime!.minute)
          : null,
      examDate: _examDate,
      questions: _questions,
      status: status,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        final shouldPop = await _showExitConfirmation();
        if (shouldPop == true && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          elevation: 0,
          toolbarHeight: context.h(7.5),          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () async {
              final shouldPop = await _showExitConfirmation();
              if (shouldPop == true && context.mounted) {
                context.pop();
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إنشاء امتحان جديد',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  letterSpacing: 0,
                ),
              ),
              if (_lastSaved != null)
                Text(
                  'آخر حفظ: ${DateFormat('hh:mm a', 'ar').format(_lastSaved!)}',
                  style: TextStyle(
                    fontSize: context.isMobile ? context.f(3) : context.f(2.8),
                    color: Colors.grey[600],
                    letterSpacing: 0,
                  ),
                ),
            ],
          ),
          actions: [
            if (_isSaving)
              const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        body: BlocConsumer<ExamsCubit, ExamsState>(
          listener: (context, state) {
            if (state is ExamCreated) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.isDraft
                        ? 'تم حفظ المسودة بنجاح'
                        : 'تم إنشاء الامتحان ونشره بنجاح',
                  ),
                  backgroundColor: Colors.green,
                ),
              );
              // Only pop if published, stay on screen if draft
              if (!state.isDraft) {
                // Pop with true to trigger refresh in ExamsListScreen
                context.pop(true);
              } else {
                // Update last saved time for draft
                setState(() {
                  _lastSaved = DateTime.now();
                  _isSaving = false;
                });
              }
            } else if (state is ExamsError) {
              setState(() => _isSaving = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is DraftSaved) {
              // Auto-save completed
              setState(() {
                _lastSaved = DateTime.now();
                _isSaving = false;
              });
            }
          },
          builder: (context, state) {
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Step 1: Basic Info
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

                  const SizedBox(height: 16),

                  // Step 2: Questions
                  _buildSectionCard(
                    title: 'الأسئلة (${_questions.length})',
                    icon: Icons.help_outline_rounded,
                    children: [
                      // ✅ زرار إضافة سؤال جديد في الأول (فوق)
                      _buildAddQuestionButton(),
                      const SizedBox(height: 16),
                      if (_questions.isEmpty)
                        _buildEmptyQuestionsState()
                      else
                        _buildQuestionsList(),
                    ],
                  ),

                  const SizedBox(height: 80), // Space for bottom buttons
                ],
              ),
            );
          },
        ),
        bottomNavigationBar: _buildBottomActions(
          context.watch<ExamsCubit>().state is ExamCreating,
        ),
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
      onChanged: (_) => setState(() {}),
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
                        ? DateFormat('EEEE، dd MMMM yyyy', 'ar').format(_examDate!)
                        : 'اختر تاريخ الامتحان',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: _examDate != null
                          ? FontWeight.w600
                          : FontWeight.normal,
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
                          _startTime != null
                              ? _startTime!.format(context)
                              : 'من',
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
                            fontWeight: _endTime != null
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
          ],
        ),
      ],
    );
  }

  Widget _buildGroupsSelector() {
    return BlocBuilder<GroupsCubit, GroupsState>(
      builder: (context, state) {
        if (state is GroupsLoaded) {
          final groups = state.groups
              .where((g) => g.isActive && !g.isArchived)
              .toList();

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

  Widget _buildEmptyQuestionsState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.quiz_outlined,
              size: 24,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'لم تضف أي أسئلة بعد',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'اضغط الزر بالأسفل لإضافة سؤال',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionsList() {
    return Column(
      children: _questions.asMap().entries.map((entry) {
        final index = entry.key;
        final question = entry.value;
        
        return QuestionPreviewCard(
          question: question,
          questionNumber: index + 1,
          onEdit: () => _editQuestion(index),
          onDelete: () => _deleteQuestion(index),
          onMoveUp: index > 0 ? () => _moveQuestion(index, index - 1) : null,
          onMoveDown: index < _questions.length - 1
              ? () => _moveQuestion(index, index + 1)
              : null,
        );
      }).toList(),
    );
  }

  Widget _buildAddQuestionButton() {
    return ElevatedButton.icon(
      onPressed: _addQuestion,
      icon: const Icon(Icons.add),
      label: const Text(
        'إضافة سؤال',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          letterSpacing: 0,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildBottomActions(bool isCreating) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: isCreating ? null : _saveDraft,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: AppColors.primary, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'حفظ كمسودة',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: isCreating ? null : _saveAndPublish,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isCreating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'حفظ ونشر',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Actions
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

  Future<void> _addQuestion() async {
    final question = await context.push<ExamQuestionModel>(
      '/add-edit-question',
      extra: {
        'questionNumber': _questions.length + 1,
        'existingQuestion': null,
      },
    );

    if (question != null) {
      setState(() {
        _questions.add(question.copyWith(orderIndex: _questions.length));
      });
    }
  }

  Future<void> _editQuestion(int index) async {
    final question = await context.push<ExamQuestionModel>(
      '/add-edit-question',
      extra: {
        'questionNumber': index + 1,
        'existingQuestion': _questions[index],
      },
    );

    if (question != null) {
      setState(() {
        _questions[index] = question;
      });
    }
  }

  void _deleteQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
      // Re-index remaining questions
      for (int i = 0; i < _questions.length; i++) {
        _questions[i] = _questions[i].copyWith(orderIndex: i);
      }
    });
  }

  void _moveQuestion(int from, int to) {
    setState(() {
      final question = _questions.removeAt(from);
      _questions.insert(to, question);
      // Re-index all questions
      for (int i = 0; i < _questions.length; i++) {
        _questions[i] = _questions[i].copyWith(orderIndex: i);
      }
    });
  }

  void _saveDraft() {
    if (!_validateBasicInfo()) return;

    final exam = _buildExamModel(ExamStatus.draft);
    context.read<ExamsCubit>().createExam(exam, saveAsDraft: true);
  }

  void _saveAndPublish() {
    if (!_validateBasicInfo()) return;

    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب إضافة سؤال واحد على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final exam = _buildExamModel(ExamStatus.published);
    context.read<ExamsCubit>().createExam(exam, saveAsDraft: false);
  }

  bool _validateBasicInfo() {
    if (!_formKey.currentState!.validate()) {
      return false;
    }

    if (_selectedGroupIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب اختيار مجموعة واحدة على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return false;
    }

    if (_hasSchedule && (_startTime != null && _endTime != null)) {
      final start = Duration(hours: _startTime!.hour, minutes: _startTime!.minute);
      final end = Duration(hours: _endTime!.hour, minutes: _endTime!.minute);

      if (end <= start) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('وقت الانتهاء يجب أن يكون بعد وقت البدء'),
            backgroundColor: Colors.orange,
          ),
        );
        return false;
      }
    }

    return true;
  }

  Future<bool?> _showExitConfirmation() {
    if (_titleController.text.isEmpty && _questions.isEmpty) {
      return Future.value(true);
    }

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'تأكيد الخروج',
          style: TextStyle(letterSpacing: 0),
        ),
        content: const Text(
          'هل تريد الخروج؟ سيتم حفظ التغييرات تلقائياً كمسودة.',
          style: TextStyle(letterSpacing: 0),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              await _autoSaveDraft();
              if (context.mounted) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('خروج'),
          ),
        ],
      ),
    );
  }
}

