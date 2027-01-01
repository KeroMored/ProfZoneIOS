// ignore_for_file: prefer_is_empty

import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../widgets/exam_kit.dart';
import '../widgets/exam_section_card.dart';
import '../../data/models/exam_question_model.dart';

class AddEditQuestionScreen extends StatefulWidget {
  final int questionNumber;
  final ExamQuestionModel? existingQuestion;

  const AddEditQuestionScreen({
    super.key,
    required this.questionNumber,
    this.existingQuestion,
  });

  @override
  State<AddEditQuestionScreen> createState() => _AddEditQuestionScreenState();
}

class _AddEditQuestionScreenState extends State<AddEditQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [];
  
  int _correctAnswerIndex = 0;
  int _numberOfOptions = 4;
  
  // Image handling
  File? _selectedImage;
  String? _uploadedImageUrl;
  bool _isUploadingImage = false;
  final ImagePicker _imagePicker = ImagePicker();

  bool get isEditing => widget.existingQuestion != null;

  @override
  void initState() {
    super.initState();
    
    if (isEditing) {
      final question = widget.existingQuestion!;
      _questionController.text = question.questionText;
      _uploadedImageUrl = question.imageUrl;
      _correctAnswerIndex = question.correctAnswerIndex;
      _numberOfOptions = question.options.length;
      
      for (int i = 0; i < _numberOfOptions; i++) {
        final controller = TextEditingController(text: question.options[i]);
        _optionControllers.add(controller);
      }
    } else {
      // Initialize with 4 empty options
      for (int i = 0; i < 4; i++) {
        _optionControllers.add(TextEditingController());
      }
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

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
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

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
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
            content: Text('فشل التقاط الصورة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _uploadedImageUrl = null;
    });
  }

  Future<String?> _uploadImage(File imageFile) async {
    try {
      setState(() {
        _isUploadingImage = true;
      });

      final fileName = 'question_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('exam_questions')
          .child(fileName);

      final uploadTask = await storageRef.putFile(imageFile);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      setState(() {
        _isUploadingImage = false;
      });

      return downloadUrl;
    } catch (e) {
      setState(() {
        _isUploadingImage = false;
      });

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

  void _updateNumberOfOptions(int newCount) {
    setState(() {
      if (newCount > _numberOfOptions) {
        // Add new option controllers
        for (int i = _numberOfOptions; i < newCount; i++) {
          _optionControllers.add(TextEditingController());
        }
      } else if (newCount < _numberOfOptions) {
        // Remove extra controllers
        for (int i = _numberOfOptions - 1; i >= newCount; i--) {
          _optionControllers[i].dispose();
          _optionControllers.removeAt(i);
        }
        // Adjust correct answer if needed
        if (_correctAnswerIndex >= newCount) {
          _correctAnswerIndex = newCount - 1;
        }
      }
      _numberOfOptions = newCount;
    });
  }

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Get options text
    final options = _optionControllers
        .take(_numberOfOptions)
        .map((c) => c.text.trim())
        .toList();

    // Check for duplicate options
    final uniqueOptions = options.toSet();
    if (uniqueOptions.length != options.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يمكن أن يكون هناك خيارات متطابقة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Upload image if selected
    String? imageUrl = _uploadedImageUrl;
    if (_selectedImage != null) {
      imageUrl = await _uploadImage(_selectedImage!);
      if (imageUrl == null) {
        // Upload failed
        return;
      }
    }

    // Get question text - if empty, use a space to avoid null
    final questionText = _questionController.text.trim().isEmpty 
        ? ' ' 
        : _questionController.text.trim();

    final question = isEditing
        ? widget.existingQuestion!.copyWith(
            questionText: questionText,
            imageUrl: imageUrl,
            options: options,
            correctAnswerIndex: _correctAnswerIndex,
          )
        : ExamQuestionModel.create(
            questionText: questionText,
            imageUrl: imageUrl,
            options: options,
            correctAnswerIndex: _correctAnswerIndex,
            orderIndex: widget.questionNumber - 1,
          );

    if (mounted) {
      context.pop(question);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ExamKit.appBar(
        context,
        title: isEditing
            ? 'السؤال ${widget.questionNumber}'
            : 'سؤال جديد ${widget.questionNumber}',
        subtitle: 'نص السؤال والإجابات',
        actions: [
          if (_isUploadingImage)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TeacherButton(
              label: isEditing ? 'حفظ' : 'إضافة',
              icon: Icons.check_rounded,
              onPressed: _saveQuestion,
              expanded: false,
              height: 38,
              labelSize: 12.5,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Question Text
            _buildSectionCard(
              title: 'نص السؤال',
              icon: Icons.help_outline_rounded,
              children: [
                TextFormField(
                  controller: _questionController,
                  minLines: 3,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    hintText: 'اكتب نص السؤال هنا... (اختياري إذا أضفت صورة)',
                    helperText: 'يمكنك ترك النص فارغاً إذا كانت الصورة تحتوي على السؤال',
                    helperMaxLines: 2,
                  ),
                  // No validator - optional field
                ),
                const SizedBox(height: 16),
                // Image picker section
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'صورة السؤال (اختياري)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_selectedImage == null && _uploadedImageUrl == null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TeacherButton(
                              label: 'من المعرض',
                              icon: Icons.photo_library_outlined,
                              onPressed: _pickImageFromGallery,
                              style: TeacherButtonStyle.tonal,
                              height: 46,
                              labelSize: 13,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TeacherButton(
                              label: 'الكاميرا',
                              icon: Icons.camera_alt_outlined,
                              onPressed: _pickImageFromCamera,
                              style: TeacherButtonStyle.tonal,
                              height: 46,
                              labelSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: _selectedImage != null
                                ? Image.file(
                                    _selectedImage!,
                                    height: 200,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                : Image.network(
                                    _uploadedImageUrl!,
                                    height: 200,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        height: 200,
                                        decoration: BoxDecoration(
                                          color: Colors.grey[200],
                                          borderRadius: BorderRadius.circular(12),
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
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Row(
                              children: [
                                // Change image button
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('تغيير الصورة'),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ListTile(
                                                leading: const Icon(Icons.photo_library_rounded),
                                                title: const Text('من المعرض'),
                                                onTap: () {
                                                  Navigator.pop(context);
                                                  _pickImageFromGallery();
                                                },
                                              ),
                                              ListTile(
                                                leading: const Icon(Icons.camera_alt_rounded),
                                                title: const Text('الكاميرا'),
                                                onTap: () {
                                                  Navigator.pop(context);
                                                  _pickImageFromCamera();
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                    tooltip: 'تغيير الصورة',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Remove image button
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: _removeImage,
                                    tooltip: 'حذف الصورة',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Number of Options
            _buildSectionCard(
              title: 'عدد الخيارات',
              icon: Icons.format_list_numbered_rounded,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'اختر عدد الخيارات (2-4)',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 2, label: Text('2')),
                        ButtonSegment(value: 3, label: Text('3')),
                        ButtonSegment(value: 4, label: Text('4')),
                      ],
                      selected: {_numberOfOptions},
                      showSelectedIcon: false,
                      onSelectionChanged: (Set<int> newSelection) {
                        _updateNumberOfOptions(newSelection.first);
                      },
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        side: const WidgetStatePropertyAll(
                          BorderSide(color: AppColors.border),
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.primary.withValues(alpha: 0.07)
                              : AppColors.surface,
                        ),
                        textStyle: const WidgetStatePropertyAll(
                          TextStyle(
                            fontFamily: 'Zain',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Options
            _buildSectionCard(
              title: 'الخيارات',
              icon: Icons.checklist_rounded,
              children: [
                for (int i = 0; i < _numberOfOptions; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _buildOptionField(i),
                ],
                const SizedBox(height: 14),
                Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'اضغط على الدائرة لاختيار الإجابة الصحيحة',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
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

  Widget _buildOptionField(int index) {
    final isCorrect = _correctAnswerIndex == index;
    final optionLabel = String.fromCharCode(65 + index); // A, B, C, D

    return Row(
      children: [
        // Correct Answer Radio Button
        GestureDetector(
          onTap: () {
            setState(() {
              _correctAnswerIndex = index;
            });
          },
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCorrect
                  ? const Color(0xFF10B981).withValues(alpha: 0.10)
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: isCorrect
                    ? const Color(0xFF10B981)
                    : AppColors.border,
                width: isCorrect ? 1.5 : 1,
              ),
            ),
            child: Icon(
              isCorrect ? Icons.check_rounded : null,
              color: const Color(0xFF10B981),
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Option Field
        Expanded(
          child: TextFormField(
            controller: _optionControllers[index],
            minLines: 1,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              hintText: 'الخيار $optionLabel',
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              filled: true,
              fillColor: isCorrect
                  ? const Color(0xFF10B981).withValues(alpha: 0.04)
                  : null,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'يرجى إدخال الخيار $optionLabel';
              }
              if (value.trim().length < 1) {
                return 'الخيار قصير جداً';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }
}

