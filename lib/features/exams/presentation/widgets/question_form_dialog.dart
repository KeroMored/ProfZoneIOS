import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_question_model.dart';

class QuestionFormDialog extends StatefulWidget {
  final int questionNumber;
  final ExamQuestionModel? existingQuestion;

  const QuestionFormDialog({
    super.key,
    required this.questionNumber,
    this.existingQuestion,
  });

  @override
  State<QuestionFormDialog> createState() => _QuestionFormDialogState();
}

class _QuestionFormDialogState extends State<QuestionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );

  int _correctAnswerIndex = 0;

  @override
  void initState() {
    super.initState();

    if (widget.existingQuestion != null) {
      _questionController.text = widget.existingQuestion!.questionText;
      for (int i = 0; i < 4; i++) {
        _optionControllers[i].text = widget.existingQuestion!.options[i];
      }
      _correctAnswerIndex = widget.existingQuestion!.correctAnswerIndex;
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth > 600 ? 600.0 : screenWidth * 0.9;
    
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        width: dialogWidth,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          widget.existingQuestion != null
                              ? 'تعديل السؤال ${widget.questionNumber}'
                              : 'سؤال ${widget.questionNumber}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Question Text
                  TextFormField(
                    controller: _questionController,
                    minLines: 3,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      labelText: 'نص السؤال *',
                      hintText: 'اكتب السؤال هنا...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال نص السؤال';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 24),

                  // Options
                  const Text(
                    'الخيارات',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'اختر الإجابة الصحيحة بالضغط على ✓',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 16),

                  ...List.generate(4, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildOptionField(index),
                    );
                  }),

                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'إلغاء',
                          style: TextStyle(letterSpacing: 0),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: ElevatedButton(
                          onPressed: _saveQuestion,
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
                          child: Text(
                            widget.existingQuestion != null ? 'حفظ التعديلات' : 'إضافة السؤال',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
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

  Widget _buildOptionField(int index) {
    final isCorrect = _correctAnswerIndex == index;
    final labels = ['أ', 'ب', 'ج', 'د'];

    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: isCorrect
              ? Colors.green.withValues(alpha: 0.5)
              : Colors.grey[300]!,
          width: isCorrect ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
        color: isCorrect
            ? Colors.green.withValues(alpha: 0.05)
            : Colors.transparent,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Correct Answer Checkbox
            InkWell(
              onTap: () => setState(() => _correctAnswerIndex = index),
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(12),
              ),
              child: Container(
                width: 56,
                decoration: BoxDecoration(
                  color: isCorrect
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    isCorrect ? Icons.check_circle : Icons.circle_outlined,
                    color: isCorrect ? Colors.green : Colors.grey[400],
                    size: 24,
                  ),
                ),
              ),
            ),

            // Option Label
            Container(
              width: 40,
              alignment: Alignment.center,
              child: Text(
                labels[index],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isCorrect ? Colors.green : Colors.grey[700],
                  letterSpacing: 0,
                ),
              ),
            ),

            // Text Field
            Expanded(
              child: TextFormField(
                controller: _optionControllers[index],
                minLines: 1,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: 'الخيار ${labels[index]}',
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'يرجى إدخال الخيار';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveQuestion() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final question = ExamQuestionModel.create(
      questionText: _questionController.text.trim(),
      options: _optionControllers.map((c) => c.text.trim()).toList(),
      correctAnswerIndex: _correctAnswerIndex,
      orderIndex: widget.questionNumber - 1,
    );

    Navigator.pop(context, question);
  }
}

