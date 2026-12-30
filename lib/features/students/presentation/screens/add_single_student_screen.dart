import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

import '../../data/models/student_model.dart';

class AddSingleStudentScreen extends StatefulWidget {
  final String teacherId;
  final StudentModel? existingStudent; // للتعديل
  final String? linkId; // للتعديل
  final String? groupId; // للإضافة مباشرة لمجموعة
  final String? groupName; // للإضافة مباشرة لمجموعة

  const AddSingleStudentScreen({
    super.key,
    required this.teacherId,
    this.existingStudent,
    this.linkId,
    this.groupId,
    this.groupName,
  });

  @override
  State<AddSingleStudentScreen> createState() => _AddSingleStudentScreenState();
}

class _AddSingleStudentScreenState extends State<AddSingleStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _parentPhoneController = TextEditingController();

  bool _isLoading = false;
  bool get _isEditMode => widget.existingStudent != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode && widget.existingStudent != null) {
      _nameController.text = widget.existingStudent!.name;
      _phoneController.text = widget.existingStudent!.phone;
      _parentPhoneController.text = widget.existingStudent!.parentPhone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _parentPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEditMode ? 'تعديل بيانات الطالب' : 'طالب جديد',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Name Field
              _buildTextField(
                controller: _nameController,
                label: 'اسم الطالب *',
                icon: Icons.person,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'من فضلك أدخل اسم الطالب';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Student Phone Field
              _buildTextField(
                controller: _phoneController,
                label: 'رقم هاتف الطالب',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  // Optional field - no validation
                  if (value != null && value.trim().isNotEmpty && value.trim().length < 11) {
                    return 'رقم الهاتف غير صحيح';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Parent Phone Field
              _buildTextField(
                controller: _parentPhoneController,
                label: 'رقم هاتف ولي الأمر',
                icon: Icons.phone_in_talk,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  // Optional field - no validation
                  if (value != null && value.trim().isNotEmpty && value.trim().length < 11) {
                    return 'رقم الهاتف غير صحيح';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 32),
              
              // Submit Button
              TeacherButton(
                label: _isEditMode ? 'حفظ التعديلات' : 'إضافة الطالب',
                icon: _isEditMode ? Icons.save_rounded : Icons.person_add_alt_1_rounded,
                loading: _isLoading,
                onPressed: _isLoading ? null : _handleSubmit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: context.w(3.5),
          vertical: context.h(1.8),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        labelStyle: const TextStyle(
          fontSize: 13.5,
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
      validator: validator,
    );
  }

  /// Generate unique 6-digit student code using Firestore counter
  Future<String> _generateStudentCode() async {
    final counterRef = FirebaseFirestore.instance
        .collection('counters')
        .doc('studentCode');
    
    // Atomic increment using transaction
    final newCode = await FirebaseFirestore.instance.runTransaction<String>((transaction) async {
      final counterDoc = await transaction.get(counterRef);
      
      int currentValue;
      if (!counterDoc.exists) {
        // Initialize counter starting from 100000 (6 digits)
        currentValue = 100000;
        transaction.set(counterRef, {
          'value': currentValue,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        // Increment existing counter
        currentValue = (counterDoc.data()?['value'] as int? ?? 100000);
        
        // Safety check: ensure we don't exceed 999999
        if (currentValue >= 999999) {
          throw Exception('تم استنفاد جميع أكواد الطلاب المتاحة');
        }
        
        currentValue++;
        transaction.update(counterRef, {
          'value': currentValue,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
      
      return currentValue.toString();
    });
    
    return newCode;
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isEditMode && widget.existingStudent != null) {
        // Edit mode - update existing student
        await FirebaseFirestore.instance
            .collection('students')
            .doc(widget.existingStudent!.id)
            .update({
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'parentPhone': _parentPhoneController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Update ALL teacher_student_links for this student (denormalized data)
        final linksSnapshot = await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .where('studentId', isEqualTo: widget.existingStudent!.id)
            .get();
        
        // Batch update all links
        final batch = FirebaseFirestore.instance.batch();
        for (var doc in linksSnapshot.docs) {
          batch.update(doc.reference, {
            'studentName': _nameController.text.trim(),
            'studentPhone': _phoneController.text.trim(),
          });
        }
        await batch.commit();

        if (!mounted) return;
        
        Navigator.pop(context, true); // Return true to indicate success
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم تحديث بيانات الطالب بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        // Add mode - create new student
        // Generate unique 6-digit student code
        final studentCode = await _generateStudentCode();
        
        final student = StudentModel(
          id: studentCode, // Use studentCode as document ID
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim().isEmpty ? '' : _phoneController.text.trim(),
          parentPhone: _parentPhoneController.text.trim().isEmpty ? '' : _parentPhoneController.text.trim(),
          grade: widget.groupName ?? '', // Use group name if provided
          gender: StudentGender.male,
          studentCode: studentCode,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        // Create student document in students collection
        await FirebaseFirestore.instance
            .collection('students')
            .doc(studentCode) // Use studentCode as document ID
            .set(student.toFirestore());

        // Create teacher-student link
        final linkId = const Uuid().v4();
        final link = TeacherStudentLink(
          id: linkId,
          teacherId: widget.teacherId,
          studentId: studentCode, // Use studentCode
          groupId: widget.groupId ?? '', // Use groupId if provided
          linkedAt: DateTime.now(),
          isActive: true,
          studentName: student.name,
          studentPhone: student.phone,
          studentGrade: student.grade,
          teacherName: '',
          subject: '',
          groupName: widget.groupName ?? '', // Use groupName if provided
        );

        // الإضافة من صفحة الطلاب مش من جوه مجموعة: مانكتبش groupId/groupName
        // فاضيين، عشان مايبقاش للطالب رابط «مجموعة من غير اسم».
        final linkData = link.toFirestore();
        if (widget.groupId == null || widget.groupId!.isEmpty) {
          linkData.remove('groupId');
          linkData.remove('groupName');
        }

        await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .doc(linkId)
            .set(linkData);

        // ✅ تحديث الكاش فورًا - الطالب الجديد هيظهر في البحث
        print('✅ New student added to Firestore - will be automatically cached');

        // If adding to a group, increment studentCount
        if (widget.groupId != null && widget.groupId!.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('groups')
              .doc(widget.groupId)
              .update({
            'studentCount': FieldValue.increment(1),
          });
        }

        // NOTE: We do NOT create a user document in 'users' collection here
        // The user document will be created ONLY when the student first logs in

        if (!mounted) return;
        
        Navigator.pop(context, student);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم إضافة الطالب بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

