// ignore_for_file: use_build_context_synchronously

import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_question_model.dart';

class QuestionFormScreen extends StatefulWidget {
  final int questionNumber;
  final ExamQuestionModel? existingQuestion;

  const QuestionFormScreen({
    super.key,
    required this.questionNumber,
    this.existingQuestion,
  });

  @override
  State<QuestionFormScreen> createState() => _QuestionFormScreenState();
}

class _QuestionFormScreenState extends State<QuestionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );

  int _correctAnswerIndex = 0;
  File? _selectedImage;
  String? _imageUrl;
  bool _isUploadingImage = false;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();

    if (widget.existingQuestion != null) {
      _questionController.text = widget.existingQuestion!.questionText;
      
      // Fill existing options
      final existingOptions = widget.existingQuestion!.options;
      for (int i = 0; i < existingOptions.length && i < 4; i++) {
        _optionControllers[i].text = existingOptions[i];
      }
      
      _correctAnswerIndex = widget.existingQuestion!.correctAnswerIndex;
      _imageUrl = widget.existingQuestion!.imageUrl;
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: context.h(7.5),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary, size: 22),
        ),
        title: Text(
          widget.existingQuestion != null
              ? 'تعديل السؤال ${widget.questionNumber}'
              : 'سؤال ${widget.questionNumber}',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saveQuestion,
            child: Text(
              widget.existingQuestion != null ? 'حفظ' : 'إضافة',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Question Text
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'نص السؤال',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _questionController,
                    minLines: 4,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    style: const TextStyle(fontSize: 16, letterSpacing: 0),
                    decoration: InputDecoration(
                      hintText: 'اكتب السؤال هنا...',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.primary, width: 2),
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال نص السؤال';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Image Section
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.image_outlined,
                          color: Colors.blue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'صورة السؤال (اختياري)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0,
                              ),
                            ),
                            Text(
                              'يمكنك إضافة صورة للسؤال',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                letterSpacing: 0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  if (_selectedImage != null || _imageUrl != null) ...[
                    // Show image preview
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _selectedImage != null
                              ? Image.file(
                                  _selectedImage!,
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  _imageUrl!,
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      height: 200,
                                      color: Colors.grey[200],
                                      child: const Center(
                                        child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
                                      ),
                                    );
                                  },
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      height: 200,
                                      color: Colors.grey[100],
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          value: loadingProgress.expectedTotalBytes != null
                                              ? loadingProgress.cumulativeBytesLoaded /
                                                  loadingProgress.expectedTotalBytes!
                                              : null,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                        // Remove button
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Material(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedImage = null;
                                  _imageUrl = null;
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(Icons.close, color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  
                  // Pick image button
                  if (_selectedImage == null && _imageUrl == null)
                    OutlinedButton.icon(
                      onPressed: _isUploadingImage ? null : _pickImage,
                      icon: _isUploadingImage
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_photo_alternate),
                      label: Text(
                        _isUploadingImage ? 'جاري التحميل...' : 'إضافة صورة',
                        style: const TextStyle(letterSpacing: 0),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        side: BorderSide(color: Colors.blue.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Options Section
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.checklist_rounded,
                          color: Colors.green,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الخيارات',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0,
                              ),
                            ),
                            Text(
                              'اختر الإجابة الصحيحة • اترك الخيارات فارغة إذا لم تكن بحاجة إليها',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                letterSpacing: 0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  ...List.generate(4, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildOptionField(index),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 80), // Space for bottom button
          ],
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
              ? const Color(0xFF10B981).withValues(alpha: 0.55)
              : AppColors.border,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
        color: isCorrect
            ? const Color(0xFF10B981).withValues(alpha: 0.05)
            : AppColors.surface,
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
              child: SizedBox(
                width: 44,
                child: Center(
                  child: Icon(
                    isCorrect ? Icons.check_circle_rounded : Icons.circle_outlined,
                    color: isCorrect
                        ? const Color(0xFF10B981)
                        : AppColors.border,
                    size: 21,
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
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isCorrect
                      ? const Color(0xFF10B981)
                      : AppColors.textSecondary,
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
                  hintText: 'الخيار ${labels[index]} (اختياري)',
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                ),
                validator: (value) {
                  // Check if this is the correct answer or if any previous option is filled
                  if (isCorrect && (value == null || value.trim().isEmpty)) {
                    return 'يجب ملء الإجابة الصحيحة';
                  }
                  
                  // Check if there are options after this one that are filled
                  if (value != null && value.trim().isNotEmpty) {
                    return null; // This option is filled, no problem
                  }
                  
                  // Check if any option after this is filled
                  for (int i = index + 1; i < 4; i++) {
                    if (_optionControllers[i].text.trim().isNotEmpty) {
                      return 'يرجى ملء هذا الخيار أو إزالة الخيارات التالية';
                    }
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

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1200,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل اختيار الصورة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String?> _uploadImage() async {
    if (_selectedImage == null) return _imageUrl;

    setState(() => _isUploadingImage = true);

    try {
      final fileName = 'question_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('exam_questions')
          .child(fileName);

      final uploadTask = await storageRef.putFile(_selectedImage!);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      setState(() => _isUploadingImage = false);
      return downloadUrl;
    } catch (e) {
      setState(() => _isUploadingImage = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل رفع الصورة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Get only filled options
    final filledOptions = <String>[];
    for (final controller in _optionControllers) {
      final text = controller.text.trim();
      if (text.isNotEmpty) {
        filledOptions.add(text);
      } else {
        break; // Stop at first empty option
      }
    }

    // Validate at least 2 options
    if (filledOptions.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب إضافة خيارين على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validate correct answer is within filled options
    if (_correctAnswerIndex >= filledOptions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الإجابة الصحيحة يجب أن تكون من الخيارات المُدخلة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Upload image if selected
    String? finalImageUrl = _imageUrl;
    if (_selectedImage != null) {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      finalImageUrl = await _uploadImage();
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
      }

      if (finalImageUrl == null && _selectedImage != null) {
        // Image upload failed
        return;
      }
    }

    final question = ExamQuestionModel.create(
      questionText: _questionController.text.trim(),
      imageUrl: finalImageUrl,
      options: filledOptions,
      correctAnswerIndex: _correctAnswerIndex,
      orderIndex: widget.questionNumber - 1,
    );

    Navigator.pop(context, question);
  }
}

