// ignore_for_file: unnecessary_brace_in_string_interps

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_model.dart';
import '../../data/models/exam_submission_model.dart';
import '../cubit/exams_cubit.dart';
import '../cubit/exams_state.dart';

class StudentExamsScreen extends StatefulWidget {
  final String studentId;
  final String studentName;
  final List<String> studentGroupIds;

  const StudentExamsScreen({
    super.key,
    required this.studentId,
    required this.studentName,
    required this.studentGroupIds,
  });

  @override
  State<StudentExamsScreen> createState() => _StudentExamsScreenState();
}

class _StudentExamsScreenState extends State<StudentExamsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  /// تسليمات الطالب بتتقرا مرة واحدة وبتتعاد استخدامها في التابين. قبل كده
  /// كان Future جديد بيتعمل جوه build، فكل rebuild كان بيعمل قراءة تانية.
  Future<List<ExamSubmissionModel>>? _submissionsFuture;

  Future<List<ExamSubmissionModel>> _submissions() {
    return _submissionsFuture ??= context
        .read<ExamsCubit>()
        .repository
        .getStudentSubmissions(widget.studentId)
        .then(
          (result) => result.fold(
            (_) => <ExamSubmissionModel>[],
            (submissions) => submissions,
          ),
        );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // ❌ NO auto-load! User must explicitly trigger load by:
    // 1. Pressing FAB refresh button
    // 2. Pull to refresh
    // 3. Clicking the initial "عرض الامتحانات" button
  }

  void _loadExams() {
    if (mounted) {
      _submissionsFuture = null;
      context.read<ExamsCubit>().loadStudentExams(
            studentId: widget.studentId,
            groupIds: widget.studentGroupIds,
          );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'الامتحانات',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: context.isMobile ? context.f(5) : context.f(4.5),
            letterSpacing: 0,
          ),
        ),
        toolbarHeight: context.isMobile ? context.h(7) : context.h(6),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5), color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          labelStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: context.isMobile ? context.f(3.5) : context.f(3),
            letterSpacing: 0,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: context.isMobile ? context.f(3.5) : context.f(3),
            letterSpacing: 0,
          ),
          tabs: const [
            Tab(text: 'متاحة الآن'),
            Tab(text: 'قادمة'),
            Tab(text: 'السابقة'),
          ],
        ),
      ),
      body: BlocBuilder<ExamsCubit, ExamsState>(
        builder: (context, state) {
          // ✅ Show initial empty state before any load
          if (state is ExamsInitial) {
            return _buildInitialEmptyState();
          }
          
          if (state is ExamsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is StudentExamsLoaded) {
            return TabBarView(
              controller: _tabController,
              children: [
                _buildAvailableExams(state.availableExams),
                _buildUpcomingExams(state.upcomingExams),
                _buildCompletedExams(state.completedExams),
              ],
            );
          }

          if (state is ExamsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: context.isMobile ? context.icon(16) : context.icon(14), color: Colors.red[300]),
                  SizedBox(height: context.h(2)),
                  Text(
                    state.message,
                    style: TextStyle(fontSize: context.isMobile ? context.f(4) : context.f(3.5)),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: context.h(2)),
                  ElevatedButton.icon(
                    onPressed: _loadExams,
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          return _buildInitialEmptyState();
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'student_exams_refresh_fab', // ✅ Unique hero tag
        onPressed: () {
          _loadExams();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.refresh, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text('جاري تحديث الامتحانات...'),
                ],
              ),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        },
        backgroundColor: AppColors.primary,
        child: Icon(
          Icons.refresh_rounded,
          size: context.isMobile ? context.icon(7) : context.icon(6),
          color: Colors.white, // ✅ Explicit white color
        ),
      ),
    );
  }

  Widget _buildAvailableExams(List<ExamModel> exams) {
    if (exams.isEmpty) {
      return _buildEmptyState(
        icon: Icons.quiz_outlined,
        title: 'لا توجد امتحانات متاحة حالياً',
        message: 'سيتم إشعارك عند توفر امتحان جديد',
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadExams(),
      child: FutureBuilder<List<ExamSubmissionModel>>(
        future: _submissions(),
        builder: (context, snapshot) {
          final submissions = snapshot.data ?? [];
          final submissionsMap = {for (var s in submissions) s.examId: s};

          return AnimationLimiter(
            child: ListView.builder(
              padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
              itemCount: exams.length,
              itemBuilder: (context, index) {
                final exam = exams[index];
                final submission = submissionsMap[exam.id];
                return AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 375),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: _buildAvailableExamCard(exam, submission),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildUpcomingExams(List<ExamModel> exams) {
    if (exams.isEmpty) {
      return _buildEmptyState(
        icon: Icons.schedule,
        title: 'لا توجد امتحانات قادمة',
        message: 'جميع الامتحانات إما متاحة أو منتهية',
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadExams(),
      child: AnimationLimiter(
        child: ListView.builder(
          padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
          itemCount: exams.length,
          itemBuilder: (context, index) {
            final exam = exams[index];
            return AnimationConfiguration.staggeredList(
              position: index,
              duration: const Duration(milliseconds: 375),
              child: SlideAnimation(
                verticalOffset: 50.0,
                child: FadeInAnimation(
                  child: _buildUpcomingExamCard(exam),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompletedExams(List<ExamModel> exams) {
    if (exams.isEmpty) {
      return _buildEmptyState(
        icon: Icons.history,
        title: 'لا توجد امتحانات سابقة',
        message: 'لم تقم بحل أي امتحان بعد',
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadExams(),
      child: FutureBuilder<List<ExamSubmissionModel>>(
        future: _submissions(),
        builder: (context, snapshot) {
          final submissions = snapshot.data ?? [];
          final submissionsMap = {for (var s in submissions) s.examId: s};

          return AnimationLimiter(
            child: ListView.builder(
              padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
              itemCount: exams.length,
              itemBuilder: (context, index) {
                final exam = exams[index];
                final submission = submissionsMap[exam.id];
                
                return AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 375),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: _buildCompletedExamCard(exam, submission),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildAvailableExamCard(ExamModel exam, ExamSubmissionModel? submission) {
    // ✅ Check if student already submitted this exam
    final bool hasCompleted = submission != null;
    
    return Container(
      margin: EdgeInsets.only(bottom: context.h(2)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasCompleted 
              ? Colors.grey.withValues(alpha: 0.3) 
              : Colors.green.withValues(alpha: 0.3), 
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: hasCompleted
                ? Colors.grey.withValues(alpha: 0.1)
                : Colors.green.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: hasCompleted 
              ? () => _showAlreadyCompletedDialog(context, exam, submission!)
              : () => _showExamConfirmationDialog(context, exam),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: hasCompleted
                        ? Colors.grey.withValues(alpha: 0.1)
                        : Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasCompleted ? Icons.check_circle_outline : Icons.check_circle, 
                        size: 16, 
                        color: hasCompleted ? Colors.grey : Colors.green,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        hasCompleted ? 'تم الانتهاء' : 'متاح الآن',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: hasCompleted ? Colors.grey : Colors.green,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Title
                Text(
                  exam.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 8),

                // Teacher name
                Row(
                  children: [
                    Icon(Icons.person, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 6),
                    Text(
                      exam.teacherName,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Questions count
                Row(
                  children: [
                    Icon(Icons.quiz, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      '${exam.questions.length} سؤال',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),

                if (exam.hasSchedule && exam.endTime != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.access_time, size: 16, color: Colors.orange),
                        const SizedBox(width: 6),
                        Text(
                          'ينتهي الساعة ${DateFormat('h:mm a', 'ar').format(exam.endTime!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.orange,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                // Start/View button
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: hasCompleted
                          ? [Colors.grey, Colors.grey.shade700]
                          : [Colors.green, Colors.green.shade700],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        hasCompleted ? Icons.info_outline : Icons.play_arrow, 
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        hasCompleted ? 'عرض النتيجة' : 'ابدأ الامتحان',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingExamCard(ExamModel exam) {
    final examDate = exam.examDate;
    final startTime = exam.startTime;

    return Container(
      margin: EdgeInsets.only(bottom: context.h(2)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule, size: 16, color: Colors.blue),
                  const SizedBox(width: 6),
                  const Text(
                    'قادم',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              exam.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),

            // Teacher name
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  exam.teacherName,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Date and time info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  if (examDate != null)
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 18, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('EEEE، dd MMMM yyyy', 'ar').format(examDate),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  if (examDate != null && startTime != null)
                    const SizedBox(height: 8),
                  if (startTime != null)
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 18, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          'من ${DateFormat('h:mm a', 'ar').format(startTime)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                        if (exam.endTime != null) ...[
                          const Text(' - ', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            DateFormat('h:mm a', 'ar').format(exam.endTime!),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            // Questions count
            Row(
              children: [
                Icon(Icons.quiz, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  '${exam.questions.length} سؤال',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedExamCard(ExamModel exam, ExamSubmissionModel? submission) {
    final percentage = submission?.percentage ?? 0;
    final isPassed = submission?.isPassed ?? false;
    
    return Container(
      margin: EdgeInsets.only(bottom: context.h(2)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPassed
              ? Colors.green.withValues(alpha: 0.3)
              : Colors.grey.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPassed
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPassed ? Icons.check_circle : Icons.info,
                        size: 16,
                        color: isPassed ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isPassed ? 'نجحت' : 'لم تنجح',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isPassed ? Colors.green : Colors.orange,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                
                // Score
                if (submission != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${percentage.toInt()}%',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              exam.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),

            // Teacher name
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  exam.teacherName,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),

            if (submission != null) ...[
              const SizedBox(height: 12),
              // Score details
              Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: Colors.green),
                  const SizedBox(width: 6),
                  Text(
                    '${submission.score.toInt()}/${submission.totalQuestions}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.timer, size: 16, color: Colors.blue),
                  const SizedBox(width: 6),
                  Text(
                    _formatDuration(submission.timeTaken),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Submission time
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey[700]),
                    const SizedBox(width: 6),
                    Text(
                      'تم التسليم: ${DateFormat('dd/MM/yyyy - hh:mm a', 'ar').format(submission.submittedAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ✅ Show confirmation dialog before starting exam
  void _showExamConfirmationDialog(BuildContext context, ExamModel exam) {
    final timeFormat = DateFormat('hh:mm a', 'ar');
    final dateFormat = DateFormat('EEEE، d MMMM', 'ar');
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.quiz,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                exam.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Exam Info
              _buildInfoRow(
                Icons.quiz,
                'عدد الأسئلة',
                '${exam.questions.length} سؤال',
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                Icons.person,
                'المدرس',
                exam.teacherName,
              ),
              
              // Schedule info if available
              if (exam.hasSchedule && exam.examDate != null) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.calendar_today,
                  'التاريخ',
                  dateFormat.format(exam.examDate!),
                ),
              ],
              
              if (exam.startTime != null && exam.endTime != null) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.schedule,
                  'الوقت',
                  '${timeFormat.format(exam.startTime!)} - ${timeFormat.format(exam.endTime!)}',
                ),
              ],
              
              const SizedBox(height: 16),
              
              // Warning box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تحذير هام',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange[900],
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '• لا يمكن حل الامتحان أكثر من مرة واحدة\n'
                            '• تأكد من اتصال الإنترنت قبل البدء\n'
                            '• سيتم حساب الوقت من لحظة البدء',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange[800],
                              height: 1.5,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              // Navigate to take exam
              context.push(
                '/take-exam',
                extra: {
                  'exam': exam,
                  'studentId': widget.studentId,
                  'studentName': widget.studentName,
                },
              );
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('بدء الامتحان'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Show dialog for already completed exam (prevent retaking)
  void _showAlreadyCompletedDialog(BuildContext context, ExamModel exam, ExamSubmissionModel submission) {
    final percentage = (submission.score / exam.questions.length * 100).toStringAsFixed(1);
    final isPassed = submission.score >= (exam.questions.length * 0.5); // 50% passing grade
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isPassed 
                    ? Colors.green.withValues(alpha: 0.1)
                    : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isPassed ? Icons.check_circle : Icons.cancel,
                color: isPassed ? Colors.green : Colors.red,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'تم إنهاء الامتحان',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Exam title
              Text(
                exam.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 16),
              
              // Score display
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isPassed
                        ? [Colors.green.shade50, Colors.green.shade100]
                        : [Colors.red.shade50, Colors.red.shade100],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isPassed ? Colors.green : Colors.red,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'نتيجتك',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${submission.score}',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: isPassed ? Colors.green : Colors.red,
                            letterSpacing: 0,
                          ),
                        ),
                        Text(
                          ' / ${exam.questions.length}',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.grey[600],
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$percentage%',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: isPassed ? Colors.green.shade700 : Colors.red.shade700,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Info box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700], size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تنبيه',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[900],
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'لقد أتممت هذا الامتحان من قبل. لا يمكن إعادة الامتحان مرة أخرى.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[800],
                              height: 1.5,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('حسناً'),
          ),
        ],
        actionsAlignment: MainAxisAlignment.center,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[700],
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}س ${minutes}د';
    } else if (minutes > 0) {
      return '${minutes}د ${seconds}ث';
    } else {
      return '${seconds}ث';
    }
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
                letterSpacing: 0,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                letterSpacing: 0,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ✅ Initial empty state - prompts user to load exams
  Widget _buildInitialEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 100,
              color: AppColors.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'الامتحانات',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'اضغط على زر التحديث لعرض امتحاناتك',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                letterSpacing: 0,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _loadExams,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(
                'عرض الامتحانات',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

