import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_model.dart';
import '../../data/models/exam_question_model.dart';
import '../cubit/exams_cubit.dart';
import '../cubit/exams_state.dart';

class ExamDetailScreen extends StatefulWidget {
  final ExamModel exam;

  const ExamDetailScreen({
    super.key,
    required this.exam,
  });

  @override
  State<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends State<ExamDetailScreen> {
  late ExamModel _exam;

  @override
  void initState() {
    super.initState();
    _exam = widget.exam;
    _loadExamDetails();
  }

  void _loadExamDetails() {
    context.read<ExamsCubit>().loadExamDetail(widget.exam.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        elevation: 0,
        toolbarHeight: context.h(7.5),        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'تفاصيل الامتحان',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontSize: 17,
            letterSpacing: 0,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.edit_rounded,
              color: AppColors.primary,
              size: context.isMobile ? context.icon(6) : context.icon(5),
            ),
            onPressed: _editExamInfo,
            tooltip: 'تعديل معلومات الامتحان',
          ),
          IconButton(
            icon: Icon(
              Icons.delete_rounded,
              color: Colors.red,
              size: context.isMobile ? context.icon(6) : context.icon(5),
            ),
            onPressed: _deleteExam,
            tooltip: 'حذف الامتحان',
          ),
        ],
      ),
      body: BlocConsumer<ExamsCubit, ExamsState>(
        listener: (context, state) {
          if (state is ExamDetailLoaded) {
            setState(() {
              _exam = state.exam;
            });
          } else if (state is ExamUpdated) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم تحديث الامتحان بنجاح'),
                backgroundColor: Colors.green,
              ),
            );
            _loadExamDetails();
          } else if (state is ExamDeleted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم حذف الامتحان بنجاح'),
                backgroundColor: Colors.green,
              ),
            );
            context.pop(true);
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
          final isLoading = state is ExamsLoading;

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async => _loadExamDetails(),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildExamInfoCard(),
                    const SizedBox(height: 16),
                    _buildQuestionsSection(),
                    const SizedBox(height: 80), // Space for FAB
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'إضافة سؤال',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }

  Widget _buildExamInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.quiz_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _exam.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getStatusText(_exam.status),
                      style: TextStyle(
                        fontSize: 14,
                        color: _getStatusColor(_exam.status),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 20),

          // Stats
          Wrap(
            spacing: 24,
            runSpacing: 16,
            children: [
              _buildInfoItem(
                Icons.help_outline_rounded,
                'عدد الأسئلة',
                '${_exam.totalQuestions} سؤال',
              ),
              _buildInfoItem(
                Icons.groups_rounded,
                'المجموعات',
                '${_exam.targetGroupIds.length} مجموعة',
              ),
            ],
          ),

          // Target Groups
          if (_exam.targetGroupNames.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),
            Text(
              'المجموعات المستهدفة:',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _exam.targetGroupNames
                  .map((name) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                            letterSpacing: 0,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],

          // Schedule Info
          if (_exam.hasSchedule) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 20,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _getScheduleText(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF59E0B),
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                letterSpacing: 0,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuestionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'الأسئلة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            Text(
              '${_exam.questions.length} سؤال',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                letterSpacing: 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_exam.questions.isEmpty)
          _buildEmptyQuestionsState()
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _exam.questions.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _buildQuestionCard(_exam.questions[index], index);
            },
          ),
      ],
    );
  }

  Widget _buildEmptyQuestionsState() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد أسئلة بعد',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'اضغط على "إضافة سؤال" لإضافة أسئلة',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String getOptionLabel(int index) => String.fromCharCode(65 + index); // A, B, C, D

  Widget _buildQuestionCard(ExamQuestionModel question, int index) {
    final questionNumber = index + 1;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$questionNumber',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'اختيار من متعدد',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    letterSpacing: 0,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_rounded, size: 20),
                color: Colors.blue,
                onPressed: () => _editQuestion(index),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'تعديل',
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_rounded, size: 20),
                color: Colors.red,
                onPressed: () => _deleteQuestion(index),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'حذف',
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Question Text
          if (question.questionText.trim().isNotEmpty)
            Text(
              question.questionText,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textPrimary,
                height: 1.5,
                letterSpacing: 0,
              ),
            ),

          // Image (if exists)
          if (question.imageUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                question.imageUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.broken_image_rounded,
                        size: 48,
                        color: Colors.grey,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // Options
          const SizedBox(height: 12),
          ...question.options.asMap().entries.map((entry) {
            final optIndex = entry.key;
            final option = entry.value;
            final isCorrect = optIndex == question.correctAnswerIndex;

            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isCorrect
                    ? const Color(0xFF10B981).withValues(alpha: 0.06)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isCorrect
                      ? const Color(0xFF10B981).withValues(alpha: 0.6)
                      : AppColors.border,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCorrect
                          ? const Color(0xFF10B981).withValues(alpha: 0.12)
                          : AppColors.background,
                      border: Border.all(
                        color: isCorrect
                            ? const Color(0xFF10B981).withValues(alpha: 0.5)
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      getOptionLabel(optIndex),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isCorrect
                            ? const Color(0xFF10B981)
                            : AppColors.textSecondary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isCorrect
                            ? const Color(0xFF0E9F6E)
                            : AppColors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  if (isCorrect)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF10B981),
                      size: 20,
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _getStatusText(ExamStatus status) {
    switch (status) {
      case ExamStatus.draft:
        return 'مسودة';
      case ExamStatus.published:
        return 'منشور';
      case ExamStatus.archived:
        return 'مؤرشف';
    }
  }

  Color _getStatusColor(ExamStatus status) {
    switch (status) {
      case ExamStatus.draft:
        return Colors.orange;
      case ExamStatus.published:
        return const Color(0xFF10B981);
      case ExamStatus.archived:
        return Colors.grey;
    }
  }

  String _getScheduleText() {
    final dateFormat = DateFormat('dd/MM/yyyy', 'ar');
    final timeFormat = DateFormat('hh:mm a', 'ar');

    String text = '';

    if (_exam.examDate != null) {
      text += dateFormat.format(_exam.examDate!);
    }

    if (_exam.startTime != null && _exam.endTime != null) {
      if (text.isNotEmpty) text += ' • ';
      text +=
          '${timeFormat.format(_exam.startTime!)} - ${timeFormat.format(_exam.endTime!)}';
    }

    return text.isEmpty ? 'موعد محدد' : text;
  }

  Future<void> _editExamInfo() async {
    final result = await context.push<bool>(
      '/edit-exam-info',
      extra: _exam,
    );

    if (result == true && mounted) {
      _loadExamDetails();
    }
  }

  Future<void> _deleteExam() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'حذف الامتحان',
          style: TextStyle(letterSpacing: 0),
        ),
        content: const Text(
          'هل أنت متأكد من حذف هذا الامتحان؟\n\nسيتم حذف جميع الأسئلة المرتبطة به.',
          style: TextStyle(letterSpacing: 0),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => context.pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context
          .read<ExamsCubit>()
          .deleteExam(_exam.id, isDraft: _exam.status == ExamStatus.draft);
    }
  }

  Future<void> _addQuestion() async {
    final question = await context.push<ExamQuestionModel>(
      '/add-edit-question',
      extra: {
        'questionNumber': _exam.questions.length + 1,
        'existingQuestion': null,
      },
    );

    if (question != null && mounted) {
      final updatedExam = _exam.copyWith(
        questions: [..._exam.questions, question],
        totalQuestions: _exam.questions.length + 1,
        updatedAt: DateTime.now(),
      );

      context.read<ExamsCubit>().updateExam(updatedExam);
    }
  }

  Future<void> _editQuestion(int index) async {
    final question = await context.push<ExamQuestionModel>(
      '/add-edit-question',
      extra: {
        'questionNumber': index + 1,
        'existingQuestion': _exam.questions[index],
      },
    );

    if (question != null && mounted) {
      final updatedQuestions = List<ExamQuestionModel>.from(_exam.questions);
      updatedQuestions[index] = question;

      final updatedExam = _exam.copyWith(
        questions: updatedQuestions,
        updatedAt: DateTime.now(),
      );

      context.read<ExamsCubit>().updateExam(updatedExam);
    }
  }

  Future<void> _deleteQuestion(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'حذف السؤال',
          style: TextStyle(letterSpacing: 0),
        ),
        content: Text(
          'هل أنت متأكد من حذف السؤال ${index + 1}؟',
          style: const TextStyle(letterSpacing: 0),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => context.pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final updatedQuestions = List<ExamQuestionModel>.from(_exam.questions);
      updatedQuestions.removeAt(index);

      // Re-index remaining questions
      for (int i = 0; i < updatedQuestions.length; i++) {
        updatedQuestions[i] = updatedQuestions[i].copyWith(orderIndex: i);
      }

      final updatedExam = _exam.copyWith(
        questions: updatedQuestions,
        totalQuestions: updatedQuestions.length,
        updatedAt: DateTime.now(),
      );

      context.read<ExamsCubit>().updateExam(updatedExam);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حذف السؤال'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

