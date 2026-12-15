// ignore_for_file: unnecessary_brace_in_string_interps

import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:no_screenshot/no_screenshot.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_model.dart';
import '../../data/models/exam_submission_model.dart';
import '../cubit/exams_cubit.dart';
import '../cubit/exams_state.dart';

class TakeExamScreen extends StatefulWidget {
  final ExamModel exam;
  final String studentId;
  final String studentName;

  const TakeExamScreen({
    super.key,
    required this.exam,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<TakeExamScreen> createState() => _TakeExamScreenState();
}

class _TakeExamScreenState extends State<TakeExamScreen> {
  int _currentQuestionIndex = 0;
  final Map<String, int> _selectedAnswers = {}; // questionId -> selectedOptionIndex
  bool _isSubmitting = false;
  DateTime? _startTime;
  Timer? _timer;
  Duration _elapsedTime = Duration.zero;
  final _noScreenshot = NoScreenshot.instance;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    _startTimer();
    _enableScreenSecurity();
    // ✅ Removed auto-submit zero score on start
    // Only submit when student actually finishes or exits
  }

  Future<void> _enableScreenSecurity() async {
    try {
      await _noScreenshot.screenshotOff();
      print('✅ Screenshot protection enabled');
    } catch (e) {
      print('❌ Error enabling screenshot protection: $e');
    }
  }

  Future<void> _disableScreenSecurity() async {
    try {
      await _noScreenshot.screenshotOn();
      print('✅ Screenshot protection disabled');
    } catch (e) {
      print('❌ Error disabling screenshot protection: $e');
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedTime = DateTime.now().difference(_startTime!);
        });
        
        // ✅ Auto-submit when exam end time is reached
        _checkAndAutoSubmit();
      }
    });
  }
  
  void _checkAndAutoSubmit() {
    // Only check if exam has schedule with end time
    if (!widget.exam.hasSchedule || widget.exam.endTime == null) return;
    
    final now = DateTime.now();
    final examEndTime = widget.exam.endTime!;
    
    // Create today's end time from exam's end time
    final todayEndTime = DateTime(
      now.year, 
      now.month, 
      now.day, 
      examEndTime.hour, 
      examEndTime.minute
    );
    
    // ✅ If current time >= end time, auto-submit
    if (now.isAfter(todayEndTime) || now.isAtSameMomentAs(todayEndTime)) {
      print('⏰ Exam time expired! Auto-submitting...');
      _autoSubmitExam();
    }
  }
  
  Future<void> _autoSubmitExam() async {
    if (_isSubmitting) return; // Prevent multiple submissions
    
    setState(() => _isSubmitting = true);
    
    await _submitExam(isAutoSubmit: true);
  }

  @override
  void dispose() {
    _disableScreenSecurity();
    _timer?.cancel();
    super.dispose();
  }

  void _selectAnswer(int optionIndex) {
    setState(() {
      final questionId = widget.exam.questions[_currentQuestionIndex].id;
      _selectedAnswers[questionId] = optionIndex;
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < widget.exam.questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  Future<void> _submitExam({bool isAutoSubmit = false}) async {
    // ✅ Skip confirmation dialog if auto-submit
    if (!isAutoSubmit) {
      // Check if all questions are answered
      if (_selectedAnswers.length < widget.exam.questions.length) {
        final unanswered = widget.exam.questions.length - _selectedAnswers.length;
        
        final shouldSubmit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text(
              'تأكيد الإرسال',
              style: TextStyle(letterSpacing: 0),
            ),
            content: Text(
              'لم تقم بالإجابة على $unanswered سؤال. هل تريد إرسال الامتحان؟',
              style: const TextStyle(letterSpacing: 0),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('إرسال'),
              ),
            ],
          ),
        );

        if (shouldSubmit != true) return;
      }
    }

    setState(() => _isSubmitting = true);

    // Calculate score
    int correctAnswers = 0;
    for (final question in widget.exam.questions) {
      final selectedAnswer = _selectedAnswers[question.id];
      if (selectedAnswer != null && selectedAnswer == question.correctAnswerIndex) {
        correctAnswers++;
      }
    }

    final score = correctAnswers.toDouble();
    final totalQuestions = widget.exam.questions.length;

    // Create submission
    final submission = ExamSubmissionModel.create(
      examId: widget.exam.id,
      studentId: widget.studentId,
      studentName: widget.studentName,
      answers: _selectedAnswers,
      score: score,
      totalQuestions: totalQuestions,
      timeTaken: _elapsedTime,
    );

    // Save submission
    if (mounted) {
      await context.read<ExamsCubit>().submitExam(submission);
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}س ${minutes}د ${seconds}ث';
    } else if (minutes > 0) {
      return '${minutes}د ${seconds}ث';
    } else {
      return '${seconds}ث';
    }
  }

  // ✅ Get timer text based on exam type
  String _getTimerText() {
    if (widget.exam.hasSchedule && widget.exam.endTime != null) {
      // Countdown mode
      final now = DateTime.now();
      final examEndTime = widget.exam.endTime!;
      final todayEndTime = DateTime(
        now.year, 
        now.month, 
        now.day, 
        examEndTime.hour, 
        examEndTime.minute
      );
      
      final remaining = todayEndTime.difference(now);
      
      if (remaining.isNegative) {
        return 'انتهى الوقت';
      }
      
      return _formatDuration(remaining);
    } else {
      // Elapsed time mode
      return _formatDuration(_elapsedTime);
    }
  }
  
  // ✅ Get timer color based on remaining time
  Color _getTimerColor() {
    if (widget.exam.hasSchedule && widget.exam.endTime != null) {
      final now = DateTime.now();
      final examEndTime = widget.exam.endTime!;
      final todayEndTime = DateTime(
        now.year, 
        now.month, 
        now.day, 
        examEndTime.hour, 
        examEndTime.minute
      );
      
      final remaining = todayEndTime.difference(now);
      
      if (remaining.isNegative) {
        return Colors.red;
      } else if (remaining.inMinutes <= 5) {
        return Colors.orange;
      }
    }
    
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final currentQuestion = widget.exam.questions[_currentQuestionIndex];
    final questionId = currentQuestion.id;
    final selectedAnswer = _selectedAnswers[questionId];
    final answeredCount = _selectedAnswers.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        final shouldExit = await showDialog<bool>(
          context: context,
          barrierDismissible: false, // Force them to choose
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'تحذير هام جداً!',
                    style: TextStyle(
                      letterSpacing: 0,
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red[200]!, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.block, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'إذا خرجت من الامتحان الآن:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.close, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ستحصل على صفر (0)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.close, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'لن تستطيع الدخول مرة أخرى',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.close, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ستفقد جميع إجاباتك',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'هل أنت متأكد من الخروج؟',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            actions: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('العودة للامتحان'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    'خروج ونهائي',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        );

        if (shouldExit == true && context.mounted) {
          // ✅ Submit zero score when exiting without completing
          final zeroSubmission = ExamSubmissionModel.create(
            examId: widget.exam.id,
            studentId: widget.studentId,
            studentName: widget.studentName,
            answers: _selectedAnswers, // Save whatever they answered
            score: 0.0, // Zero score for early exit
            totalQuestions: widget.exam.questions.length,
            timeTaken: _elapsedTime,
          );
          
          await context.read<ExamsCubit>().submitExam(zeroSubmission);
          
          if (context.mounted) {
            context.go('/student-home');
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5), color: AppColors.textPrimary),
            onPressed: () async {
              // Show exit confirmation dialog
              final shouldExit = await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  title: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'تحذير هام جداً!',
                          style: TextStyle(
                            letterSpacing: 0,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  content: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red[200]!, width: 2),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.block, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        const Text(
                          'إذا خرجت من الامتحان الآن:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Column(
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.close, color: Colors.red, size: 20),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'ستفقد جميع إجاباتك',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'هل أنت متأكد من الخروج؟',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context, false),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('العودة للامتحان'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context, true),
                        icon: const Icon(Icons.logout, color: Colors.red),
                        label: const Text(
                          'خروج ونهائي',
                          style: TextStyle(color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red, width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              );

              if (shouldExit == true && context.mounted) {
                // ✅ Submit zero score when exiting via back button
                final zeroSubmission = ExamSubmissionModel.create(
                  examId: widget.exam.id,
                  studentId: widget.studentId,
                  studentName: widget.studentName,
                  answers: _selectedAnswers, // Save whatever they answered
                  score: 0.0, // Zero score for early exit
                  totalQuestions: widget.exam.questions.length,
                  timeTaken: _elapsedTime,
                );
                
                await context.read<ExamsCubit>().submitExam(zeroSubmission);
                
                if (context.mounted) {
                  context.go('/student-home');
                }
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.exam.title,
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              Text(
                'السؤال ${_currentQuestionIndex + 1} من ${widget.exam.questions.length}',
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(3) : context.f(2.5),
                  color: AppColors.textSecondary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          actions: [
            // Timer & Countdown
            Container(
              margin: const EdgeInsets.only(left: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _getTimerColor().withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer, size: 16, color: _getTimerColor()),
                  const SizedBox(width: 6),
                  Text(
                    _getTimerText(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _getTimerColor(),
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: BlocListener<ExamsCubit, ExamsState>(
          listener: (context, state) {
            if (state is ExamSubmitted) {
              setState(() => _isSubmitting = false);
              
              // Navigate to results screen
              context.pushReplacement(
                '/exam-result',
                extra: {
                  'submission': state.submission,
                  'exam': widget.exam,
                },
              );
            } else if (state is ExamsError) {
              setState(() => _isSubmitting = false);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: Column(
            children: [
              // Progress indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: Colors.white,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تم الإجابة: $answeredCount/${widget.exam.questions.length}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                        Text(
                          '${((answeredCount / widget.exam.questions.length) * 100).toInt()}%',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: answeredCount / widget.exam.questions.length,
                        minHeight: 8,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),

              // Question content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Question card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Question number badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.7)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'السؤال ${_currentQuestionIndex + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Question text
                            Text(
                              currentQuestion.questionText,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                height: 1.5,
                                letterSpacing: 0,
                              ),
                            ),

                            // Question image
                            if (currentQuestion.imageUrl != null &&
                                currentQuestion.imageUrl!.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  currentQuestion.imageUrl!,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) {
                                      return child; // Image loaded successfully
                                    }
                                    
                                    // Show loading indicator with progress
                                    return Container(
                                      width: double.infinity,
                                      height: 200,
                                      color: Colors.grey[100],
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            CircularProgressIndicator(
                                              value: loadingProgress.expectedTotalBytes != null
                                                  ? loadingProgress.cumulativeBytesLoaded /
                                                      loadingProgress.expectedTotalBytes!
                                                  : null,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              'جاري تحميل الصورة...',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                                letterSpacing: 0,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: double.infinity,
                                      height: 200,
                                      color: Colors.red[50],
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.error_outline,
                                              size: 48,
                                              color: AppColors.error,
                                            ),
                                            const SizedBox(height: 8),
                                            const Text(
                                              'فشل تحميل الصورة',
                                              style: TextStyle(
                                                color: Colors.red,
                                                letterSpacing: 0,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Options
                      const Text(
                        'اختر الإجابة الصحيحة:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 12),

                      ...List.generate(
                        currentQuestion.options.length,
                        (index) => _buildOptionCard(
                          index: index,
                          text: currentQuestion.options[index],
                          isSelected: selectedAnswer == index,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Navigation buttons
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Previous button
                    if (_currentQuestionIndex > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _previousQuestion,
                          icon: const Icon(Icons.arrow_back),
                          label: const Text(
                            'السابق',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(color: AppColors.primary, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                    if (_currentQuestionIndex > 0)
                      const SizedBox(width: 12),

                    // Next/Submit button
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : (_currentQuestionIndex < widget.exam.questions.length - 1
                                ? _nextQuestion
                                : _submitExam),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _currentQuestionIndex < widget.exam.questions.length - 1
                                    ? Icons.arrow_forward
                                    : Icons.send,
                              ),
                        label: Text(
                          _isSubmitting
                              ? 'جاري الإرسال...'
                              : (_currentQuestionIndex < widget.exam.questions.length - 1
                                  ? 'التالي'
                                  : 'إرسال الامتحان'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            letterSpacing: 0,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _currentQuestionIndex < widget.exam.questions.length - 1
                              ? AppColors.primary
                              : Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required int index,
    required String text,
    required bool isSelected,
  }) {
    final labels = ['أ', 'ب', 'ج', 'د'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _selectAnswer(index),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : Colors.grey[300]!,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              children: [
                // Option label
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[index],
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Option text
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? AppColors.primary : Colors.black87,
                      letterSpacing: 0,
                    ),
                  ),
                ),

                // Check icon
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: AppColors.primary,
                    size: 24,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
