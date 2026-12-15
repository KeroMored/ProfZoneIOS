// ignore_for_file: unnecessary_brace_in_string_interps

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';
import 'package:confetti/confetti.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_model.dart';
import '../../data/models/exam_submission_model.dart';

class ExamResultScreen extends StatefulWidget {
  final ExamSubmissionModel submission;
  final ExamModel exam;

  const ExamResultScreen({
    super.key,
    required this.submission,
    required this.exam,
  });

  @override
  State<ExamResultScreen> createState() => _ExamResultScreenState();
}

class _ExamResultScreenState extends State<ExamResultScreen> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    
    // Play confetti if passed
    if (widget.submission.isPassed) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _confettiController.play();
      });
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hoursس ${minutes}د ${seconds}ث';
    } else if (minutes > 0) {
      return '${minutes}د ${seconds}ث';
    } else {
      return '${seconds}ث';
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = widget.submission.percentage;
    final isPassed = widget.submission.isPassed;
    final score = widget.submission.score.toInt();
    final total = widget.submission.totalQuestions;

    return Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(context.isMobile ? context.w(6) : context.w(5)),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isPassed
                            ? [Colors.green, Colors.green.shade700]
                            : [Colors.orange, Colors.orange.shade700],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isPassed ? Icons.check_circle : Icons.info,
                          size: context.isMobile ? context.icon(20) : context.icon(16),
                          color: Colors.white,
                        ),
                        SizedBox(height: context.h(2)),
                        Text(
                          isPassed ? 'نجحت!' : 'حاول مرة أخرى',
                          style: TextStyle(
                            fontSize: context.isMobile ? context.f(8) : context.f(7),
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0,
                          ),
                        ),
                        SizedBox(height: context.h(1)),
                        Text(
                          widget.exam.title,
                          style: TextStyle(
                            fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                            color: Colors.white,
                            letterSpacing: 0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
                      child: Column(
                        children: [
                          // Score card
                          Container(
                            padding: EdgeInsets.all(context.isMobile ? context.w(6) : context.w(5)),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(context.isMobile ? context.w(5) : context.w(4)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: context.isMobile ? 20 : 16,
                                  offset: Offset(0, context.h(0.5)),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // Circular percentage
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: context.isMobile ? context.w(37.5) : context.w(30),
                                      height: context.isMobile ? context.w(37.5) : context.w(30),
                                      child: CircularProgressIndicator(
                                        value: percentage / 100,
                                        strokeWidth: context.isMobile ? 12 : 10,
                                        backgroundColor: Colors.grey[200],
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          isPassed ? Colors.green : Colors.orange,
                                        ),
                                      ),
                                    ),
                                    Column(
                                      children: [
                                        Text(
                                          '${percentage.toInt()}%',
                                          style: TextStyle(
                                            fontSize: context.isMobile ? context.f(12) : context.f(10),
                                            fontWeight: FontWeight.bold,
                                            color: isPassed ? Colors.green : Colors.orange,
                                            letterSpacing: 0,
                                          ),
                                        ),
                                        Text(
                                          'النسبة المئوية',
                                          style: TextStyle(
                                            fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                                            color: AppColors.textSecondary,
                                            letterSpacing: 0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                
                                SizedBox(height: context.h(4)),

                                // Score details
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    _buildStatItem(
                                      context: context,
                                      icon: Icons.check_circle,
                                      label: 'صحيحة',
                                      value: '$score',
                                      color: Colors.green,
                                    ),
                                    Container(
                                      width: 1,
                                      height: context.h(5),
                                      color: Colors.grey[300],
                                    ),
                                    _buildStatItem(
                                      context: context,
                                      icon: Icons.cancel,
                                      label: 'خاطئة',
                                      value: '${total - score}',
                                      color: Colors.red,
                                    ),
                                    Container(
                                      width: 1,
                                      height: context.h(5),
                                      color: Colors.grey[300],
                                    ),
                                    _buildStatItem(
                                      context: context,
                                      icon: Icons.quiz,
                                      label: 'إجمالي',
                                      value: '$total',
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: context.h(2)),

                          // Time taken card
                          Container(
                            padding: EdgeInsets.all(context.isMobile ? context.w(5) : context.w(4)),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(context.isMobile ? context.w(4) : context.w(3)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: context.isMobile ? 10 : 8,
                                  offset: Offset(0, context.h(0.25)),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(context.isMobile ? context.w(3) : context.w(2.5)),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(context.isMobile ? context.w(3) : context.w(2.5)),
                                  ),
                                  child: Icon(
                                    Icons.timer,
                                    color: Colors.blue,
                                    size: context.isMobile ? context.icon(7) : context.icon(6),
                                  ),
                                ),
                                SizedBox(width: context.w(4)),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الوقت المستغرق',
                                      style: TextStyle(
                                        fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                                        color: Colors.grey,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                    SizedBox(height: context.h(0.5)),
                                    Text(
                                      _formatDuration(widget.submission.timeTaken),
                                      style: TextStyle(
                                        fontSize: context.isMobile ? context.f(5) : context.f(4.5),
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: context.h(2)),

                          // Message card
                          Container(
                            padding: EdgeInsets.all(context.isMobile ? context.w(5) : context.w(4)),
                            decoration: BoxDecoration(
                              color: isPassed
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(context.isMobile ? context.w(4) : context.w(3)),
                              border: Border.all(
                                color: isPassed
                                    ? Colors.green.withValues(alpha: 0.3)
                                    : Colors.orange.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isPassed ? Icons.sentiment_very_satisfied : Icons.sentiment_neutral,
                                  size: context.isMobile ? context.icon(10) : context.icon(8),
                                  color: isPassed ? Colors.green : Colors.orange,
                                ),
                                SizedBox(width: context.w(4)),
                                Expanded(
                                  child: Text(
                                    isPassed
                                        ? 'ممتاز! لقد اجتزت الامتحان بنجاح. استمر في التقدم!'
                                        : 'حاول مرة أخرى! لا تقلق، ستنجح في المرة القادمة.',
                                    style: TextStyle(
                                      fontSize: context.isMobile ? context.f(3.75) : context.f(3.25),
                                      fontWeight: FontWeight.w600,
                                      color: isPassed ? Colors.green.shade900 : Colors.orange.shade900,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: context.h(3)),

                          // Back button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => context.go('/student-home'),
                              icon: Icon(Icons.home, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
                              label: Text(
                                'العودة للرئيسية',
                                style: TextStyle(
                                  fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(vertical: context.isMobile ? context.h(2) : context.h(1.5)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(context.isMobile ? context.w(3) : context.w(2.5)),
                                ),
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

            // Confetti
            if (isPassed)
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  particleDrag: 0.05,
                  emissionFrequency: 0.05,
                  numberOfParticles: 20,
                  gravity: 0.2,
                  colors: const [
                    Colors.green,
                    Colors.blue,
                    Colors.pink,
                    Colors.orange,
                    Colors.purple,
                  ],
                ),
              ),
          ],
        ),
      );
  }

  Widget _buildStatItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: context.isMobile ? context.icon(8) : context.icon(6.5)),
        SizedBox(height: context.h(1)),
        Text(
          value,
          style: TextStyle(
            fontSize: context.isMobile ? context.f(6) : context.f(5),
            fontWeight: FontWeight.bold,
            color: color,
            letterSpacing: 0,
          ),
        ),
        SizedBox(height: context.h(0.5)),
        Text(
          label,
          style: TextStyle(
            fontSize: context.isMobile ? context.f(3) : context.f(2.5),
            color: AppColors.textSecondary,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}
