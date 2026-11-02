import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../auth/data/models/teacher_profile_model.dart';
import '../../../public_home/data/models/subject_model.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class EditTeacherDialog extends StatefulWidget {
  final TeacherProfileModel teacher;

  const EditTeacherDialog({
    super.key,
    required this.teacher,
  });

  @override
  State<EditTeacherDialog> createState() => _EditTeacherDialogState();
}

class _EditTeacherDialogState extends State<EditTeacherDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _passwordController;
  late final TextEditingController _bioController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  
  File? _selectedImage;
  final _selectedSubjects = <String>{};
  final _selectedGrades = <String>{};
  bool _obscurePassword = true;
  bool _changePassword = false;
  
  // Photo alignment for banner preview (vertical position -1.0 to 1.0)
  double _photoAlignmentY = 0.0;

  final List<String> _availableGrades = [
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

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.teacher.name);
    _emailController = TextEditingController(text: widget.teacher.email);
    _phoneController = TextEditingController(text: widget.teacher.phoneNumber ?? '');
    _passwordController = TextEditingController();
    _bioController = TextEditingController(text: widget.teacher.bio ?? '');
    _addressController = TextEditingController(text: widget.teacher.address ?? '');
    _cityController = TextEditingController(text: widget.teacher.city ?? '');
    
    // Initialize photo alignment from teacher data (if exists)
    _photoAlignmentY = widget.teacher.photoAlignmentY ?? 0.0;
    
    // Initialize selected subjects and grades from teacher data
    // Note: Teacher model might not have subjects/grades fields yet
    // We'll handle this gracefully
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _bioController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminCubit, AdminState>(
      listener: (context, state) {
        if (state is AdminTeacherUpdated) {
          Navigator.of(context).pop(true);
        } else if (state is AdminError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is AdminLoading;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: const Icon(
                            Icons.edit,
                            color: AppColors.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تعديل بيانات المدرس',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'قم بتحديث كافة معلومات المدرس',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: isLoading ? null : () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Profile Image
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: isLoading ? null : _pickImage,
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 50,
                                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                  backgroundImage: _selectedImage != null
                                      ? FileImage(_selectedImage!)
                                      : (widget.teacher.profileImageUrl != null
                                          ? NetworkImage(widget.teacher.profileImageUrl!)
                                          : null) as ImageProvider?,
                                  child: _selectedImage == null &&
                                          widget.teacher.profileImageUrl == null
                                      ? const Icon(
                                          Icons.person,
                                          size: 50,
                                          color: AppColors.primary,
                                        )
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(AppSpacing.xs),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // زرار معاينة الصورة
                          if (_selectedImage != null || widget.teacher.profileImageUrl != null)
                            TextButton.icon(
                              onPressed: () => _showImagePreview(context),
                              icon: const Icon(Icons.preview, size: 18),
                              label: const Text('معاينة في البانر'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Name Field
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'الاسم *',
                        hintText: 'أدخل اسم المدرس',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'الاسم مطلوب';
                        }
                        if (value.trim().length < 3) {
                          return 'الاسم يجب أن يكون 3 أحرف على الأقل';
                        }
                        return null;
                      },
                      enabled: !isLoading,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Email Field
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني *',
                        hintText: 'example@email.com',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        helperText: 'تغيير الإيميل سيتطلب إعادة تسجيل الدخول',
                        helperStyle: const TextStyle(fontSize: 11),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'البريد الإلكتروني مطلوب';
                        }
                        if (!value.contains('@') || !value.contains('.')) {
                          return 'البريد الإلكتروني غير صحيح';
                        }
                        return null;
                      },
                      enabled: !isLoading,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Phone Field
                    TextFormField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        labelText: 'رقم الهاتف *',
                        hintText: '01xxxxxxxxx',
                        prefixIcon: const Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'رقم الهاتف مطلوب';
                        }
                        if (value.length < 10) {
                          return 'رقم الهاتف يجب أن يكون 10 أرقام على الأقل';
                        }
                        return null;
                      },
                      enabled: !isLoading,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Change Password Checkbox
                    CheckboxListTile(
                      title: const Text('تغيير كلمة المرور'),
                      subtitle: const Text('اختر هذا الخيار لتعيين كلمة مرور جديدة'),
                      value: _changePassword,
                      onChanged: isLoading ? null : (value) {
                        setState(() {
                          _changePassword = value ?? false;
                          if (!_changePassword) {
                            _passwordController.clear();
                          }
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                    ),

                    // Password Field (conditional)
                    if (_changePassword) ...[
                      TextFormField(
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور الجديدة *',
                          hintText: 'أدخل كلمة المرور الجديدة',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          ),
                        ),
                        obscureText: _obscurePassword,
                        validator: (value) {
                          if (_changePassword) {
                            if (value == null || value.isEmpty) {
                              return 'كلمة المرور مطلوبة';
                            }
                            if (value.length < 6) {
                              return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                            }
                          }
                          return null;
                        },
                        enabled: !isLoading,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Bio Field
                    TextFormField(
                      controller: _bioController,
                      decoration: InputDecoration(
                        labelText: 'نبذة تعريفية',
                        hintText: 'معلومات إضافية عن المدرس',
                        prefixIcon: const Icon(Icons.info_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      maxLines: 3,
                      enabled: !isLoading,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Subjects Section
                    Text(
                      'المواد',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: SubjectModel.predefinedSubjects.map((subject) {
                        final isSelected = _selectedSubjects.contains(subject.id);
                        return FilterChip(
                          label: Text(subject.nameAr),
                          selected: isSelected,
                          onSelected: isLoading ? null : (selected) {
                            setState(() {
                              if (selected) {
                                _selectedSubjects.add(subject.id);
                              } else {
                                _selectedSubjects.remove(subject.id);
                              }
                            });
                          },
                          selectedColor: AppColors.primary.withValues(alpha: 0.2),
                          checkmarkColor: AppColors.primary,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Grades Section
                    Text(
                      'السنوات الدراسية',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: _availableGrades.map((grade) {
                        final isSelected = _selectedGrades.contains(grade);
                        return FilterChip(
                          label: Text(grade),
                          selected: isSelected,
                          onSelected: isLoading ? null : (selected) {
                            setState(() {
                              if (selected) {
                                _selectedGrades.add(grade);
                              } else {
                                _selectedGrades.remove(grade);
                              }
                            });
                          },
                          selectedColor: AppColors.secondary.withValues(alpha: 0.2),
                          checkmarkColor: AppColors.secondary,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              ),
                            ),
                            child: const Text('إلغاء'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _handleUpdate,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Text('حفظ التعديلات'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleUpdate() {
    if (!_formKey.currentState!.validate()) return;

    context.read<AdminCubit>().updateTeacher(
          teacherId: widget.teacher.id,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          password: _changePassword ? _passwordController.text : null,
          bio: _bioController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          subjects: _selectedSubjects.toList(),
          grades: _selectedGrades.toList(),
          imageFile: _selectedImage,
          photoAlignmentY: _photoAlignmentY,
        );
  }

  // معاينة الصورة كما ستظهر في البانر مع إمكانية التحريك
  void _showImagePreview(BuildContext context) {
    double tempAlignment = _photoAlignmentY;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // عنوان
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.preview, color: AppColors.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'ضبط موضع الصورة في البانر',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // البانر - بنفس المقاسات بالضبط 220px
              Container(
                height: 220,
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRect(
                  child: Stack(
                    children: [
                      // الصورة مع Transform لتحريكها
                      Positioned.fill(
                        child: OverflowBox(
                          maxHeight: double.infinity,
                          child: Transform.translate(
                            offset: Offset(0, tempAlignment * 150), // تحريك الصورة بناء على الـ slider
                            child: _selectedImage != null
                                ? Image.file(
                                    _selectedImage!,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  )
                                : (widget.teacher.profileImageUrl != null
                                    ? Image.network(
                                        widget.teacher.profileImageUrl!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) return child;
                                          return Center(
                                            child: CircularProgressIndicator(
                                              value: loadingProgress.expectedTotalBytes != null
                                                  ? loadingProgress.cumulativeBytesLoaded /
                                                      loadingProgress.expectedTotalBytes!
                                                  : null,
                                            ),
                                          );
                                        },
                                      )
                                    : Container(
                                        color: Colors.grey[200],
                                        child: const Icon(
                                          Icons.person,
                                          size: 80,
                                          color: Colors.grey,
                                        ),
                                      )),
                          ),
                        ),
                      ),
                      // Gradient overlay (نفس البانر)
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.3),
                              Colors.transparent,
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.7),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.3, 0.6, 1.0],
                          ),
                        ),
                      ),
                      // اسم المدرس
                      Positioned(
                        bottom: 16,
                        right: 16,
                        left: 16,
                        child: Text(
                          _nameController.text.trim().isEmpty
                              ? widget.teacher.name
                              : _nameController.text.trim(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Slider لتحريك الصورة
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.swap_vert, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'حرك الصورة لأعلى/أسفل',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            setDialogState(() {
                              tempAlignment = 0.0;
                            });
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('إعادة ضبط', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('⬆️', style: TextStyle(fontSize: 18)),
                        Expanded(
                          child: Slider(
                            value: tempAlignment,
                            min: -1.0,
                            max: 1.0,
                            divisions: 40,
                            activeColor: AppColors.primary,
                            label: tempAlignment == 0.0
                                ? 'الوسط'
                                : tempAlignment < 0
                                    ? 'للأعلى'
                                    : 'للأسفل',
                            onChanged: (value) {
                              setDialogState(() {
                                tempAlignment = value;
                              });
                            },
                          ),
                        ),
                        const Text('⬇️', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // أزرار الحفظ والإلغاء
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('إلغاء'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _photoAlignmentY = tempAlignment;
                          });
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم حفظ موضع الصورة ✓'),
                              backgroundColor: AppColors.success,
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'حفظ الموضع',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // ملاحظة
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blue[200]!,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'هكذا ستظهر الصورة بنفس المقاسات في الصفحة الرئيسية',
                        style: TextStyle(
                          color: Colors.blue[900],
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

