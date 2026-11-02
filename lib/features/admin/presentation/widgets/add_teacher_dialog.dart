import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../shared/widgets/buttons/animated_button.dart';
import '../../../../shared/widgets/inputs/premium_text_field.dart';
import '../../../public_home/data/models/subject_model.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AddTeacherDialog extends StatefulWidget {
  final String? adminId;
  
  const AddTeacherDialog({super.key, this.adminId});

  @override
  State<AddTeacherDialog> createState() => _AddTeacherDialogState();
}

class _AddTeacherDialogState extends State<AddTeacherDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _bioController = TextEditingController();
  
  // Payment numbers controllers (optional)
  final _instapayController = TextEditingController();
  final _orangeCashController = TextEditingController();
  final _vodafoneCashController = TextEditingController();
  
  File? _selectedImage;
  final _selectedSubjects = <String>{};
  final _selectedGrades = <String>{};
  bool _isFeatured = false;
  bool _obscurePassword = true;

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
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _bioController.dispose();
    _instapayController.dispose();
    _orangeCashController.dispose();
    _vodafoneCashController.dispose();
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

  Future<void> _handleAddTeacher() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء اختيار مادة واحدة على الأقل'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_selectedGrades.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء اختيار صف دراسي واحد على الأقل'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Get admin ID from widget parameter
    final adminId = widget.adminId;
    
    if (adminId == null || adminId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطأ: لم يتم العثور على معرف الأدمن'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Call admin cubit to create teacher with full details
    final adminCubit = context.read<AdminCubit>();
    
    await adminCubit.createTeacherWithDetails(
      email: _emailController.text.trim(),
      name: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      password: _passwordController.text,
      bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
      subjects: _selectedSubjects.toList(),
      grades: _selectedGrades.toList(),
      isFeatured: _isFeatured,
      imageFile: _selectedImage,
      createdByAdminId: adminId,
      instapayNumber: _instapayController.text.trim().isEmpty ? null : _instapayController.text.trim(),
      orangeCashNumber: _orangeCashController.text.trim().isEmpty ? null : _orangeCashController.text.trim(),
      vodafoneCashNumber: _vodafoneCashController.text.trim().isEmpty ? null : _vodafoneCashController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AdminCubit, AdminState>(
      listener: (context, adminState) {
        if (adminState is AdminTeacherCreated) {
          Navigator.of(context).pop(true);
        } else if (adminState is AdminError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(adminState.message),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Icon(
                          Icons.person_add,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'إضافة مدرس جديد',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Photo Upload Section
                  Center(
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withValues(alpha: 0.1),
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                        child: _selectedImage != null
                            ? ClipOval(
                                child: Image.file(
                                  _selectedImage!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.camera_alt,
                                    size: 40,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'إضافة صورة',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Name Field
                  PremiumTextField(
                    controller: _nameController,
                    label: 'الاسم الكامل',
                    hint: 'أدخل اسم المدرس',
                    prefixIcon: Icons.person,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال الاسم';
                      }
                      if (value.length < 3) {
                        return 'الاسم يجب أن يكون 3 أحرف على الأقل';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Email Field
                  PremiumTextField(
                    controller: _emailController,
                    label: 'البريد الإلكتروني (جوجل)',
                    hint: 'example@gmail.com',
                    prefixIcon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال البريد الإلكتروني';
                      }
                      if (!value.contains('@') || !value.contains('.')) {
                        return 'البريد الإلكتروني غير صحيح';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Phone Field
                  PremiumTextField(
                    controller: _phoneController,
                    label: 'رقم الهاتف',
                    hint: '+201XXXXXXXXX',
                    prefixIcon: Icons.phone,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال رقم الهاتف';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Password Field
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      hintText: 'كلمة مرور قوية',
                      prefixIcon: Icon(Icons.lock_outlined, color: AppColors.primary),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(color: AppColors.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال كلمة المرور';
                      }
                      if (value.length < 6) {
                        return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Bio Field
                  PremiumTextField(
                    controller: _bioController,
                    label: 'نبذة عن المدرس (اختياري)',
                    hint: 'مدرس رياضيات خبرة 10 سنوات...',
                    prefixIcon: Icons.description,
                    maxLines: 3,
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Payment Methods Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.blue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.payment, color: Colors.blue[700], size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'أرقام وسائل الدفع (اختياري)',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'سيتم عرض الأرقام المتاحة فقط للطلاب عند طلب الاشتراك',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // InstaPay Number
                        TextFormField(
                          controller: _instapayController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: 'InstaPay',
                            hintText: '01xxxxxxxxx',
                            prefixIcon: Icon(Icons.account_balance_wallet, color: Colors.purple[600]),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.purple[600]!, width: 2),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Orange Cash Number
                        TextFormField(
                          controller: _orangeCashController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: 'Orange Cash',
                            hintText: '01xxxxxxxxx',
                            prefixIcon: Icon(Icons.account_balance_wallet, color: Colors.orange[700]),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.orange[700]!, width: 2),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Vodafone Cash Number
                        TextFormField(
                          controller: _vodafoneCashController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: 'Vodafone Cash',
                            hintText: '01xxxxxxxxx',
                            prefixIcon: Icon(Icons.account_balance_wallet, color: Colors.red[700]),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.red[700]!, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Subjects Section
                  Text(
                    'المواد الدراسية *',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: SubjectModel.predefinedSubjects.map((subject) {
                      final isSelected = _selectedSubjects.contains(subject.id);
                      return FilterChip(
                        label: Text(subject.nameAr),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedSubjects.add(subject.id);
                            } else {
                              _selectedSubjects.remove(subject.id);
                            }
                          });
                        },
                        selectedColor: subject.color.withValues(alpha: 0.2),
                        checkmarkColor: subject.color,
                        labelStyle: TextStyle(
                          color: isSelected ? subject.color : null,
                          fontWeight: isSelected ? FontWeight.bold : null,
                        ),
                        avatar: isSelected
                            ? Icon(subject.icon, size: 18, color: subject.color)
                            : null,
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Grades Section
                  Text(
                    'الصفوف الدراسية *',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _availableGrades.map((grade) {
                      final isSelected = _selectedGrades.contains(grade);
                      return FilterChip(
                        label: Text(grade),
                        selected: isSelected,
                        onSelected: (selected) {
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
                        labelStyle: TextStyle(
                          color: isSelected ? AppColors.secondary : null,
                          fontWeight: isSelected ? FontWeight.bold : null,
                          fontSize: 12,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Featured Toggle
                  CheckboxListTile(
                    value: _isFeatured,
                    onChanged: (value) {
                      setState(() {
                        _isFeatured = value ?? false;
                      });
                    },
                    title: const Text('مدرس مميز (يظهر في البانر)'),
                    subtitle: const Text('سيظهر في البانر الإعلاني في الصفحة الرئيسية'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                          ),
                          child: const Text('إلغاء'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 2,
                        child: BlocBuilder<AdminCubit, AdminState>(
                          builder: (context, adminState) {
                            final isLoading = adminState is AdminLoading;
                            
                            return AnimatedButton(
                              onPressed: isLoading ? () {} : _handleAddTeacher,
                              label: 'إضافة المدرس',
                              icon: Icons.add,
                              isLoading: isLoading,
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            );
                          },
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
}

