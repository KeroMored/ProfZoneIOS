import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/theme/app_colors.dart';

import '../../data/models/student_model.dart';
import '../../data/student_group_links.dart';
import '../../../groups/data/models/group_model.dart';
import '../../../groups/presentation/widgets/group_multi_select.dart';

/// صفحة ربط طالب موجود بالكود
/// المدرس يدخل كود الطالب (6 أرقام) فقط
/// النظام يجيب بيانات الطالب ويربطه بالمدرس/المجموعة
class LinkExistingStudentScreen extends StatefulWidget {
  final String teacherId;
  final String? groupId;
  final String? groupName;

  const LinkExistingStudentScreen({
    super.key,
    required this.teacherId,
    this.groupId,
    this.groupName,
  });

  @override
  State<LinkExistingStudentScreen> createState() =>
      _LinkExistingStudentScreenState();
}

class _LinkExistingStudentScreenState extends State<LinkExistingStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  bool _isLoading = false;
  List<GroupModel> _selectedGroups = const [];
  bool _isSearching = false;
  StudentModel? _foundStudent;

  @override
  void initState() {
    super.initState();
    final groupId = widget.groupId;
    if (groupId != null && groupId.isNotEmpty) {
      _loadInitialGroup(groupId);
    }
  }

  /// لو الشاشة اتفتحت من جوه مجموعة، بنبدأ بمجموعة واحدة محددة.
  Future<void> _loadInitialGroup(String groupId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('groups')
          .doc(groupId)
          .get();
      if (!doc.exists || !mounted) return;
      setState(() => _selectedGroups = [GroupModel.fromFirestore(doc)]);
    } catch (_) {}
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('ربط طالب موجود'),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[100]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700], size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'أدخل كود الطالب المكون من 6 أرقام\nسيتم ربطه تلقائياً دون إعادة إدخال البيانات',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue[900],
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Student Code Field
              TextFormField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  labelText: 'كود الطالب *',
                  hintText: '000000',
                  prefixIcon: const Icon(Icons.badge),
                  suffixIcon: _isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: AppColors.primary, strokeWidth: 2),
                          ),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'من فضلك أدخل كود الطالب';
                  }
                  if (value.trim().length != 6) {
                    return 'الكود يجب أن يكون 6 أرقام';
                  }
                  return null;
                },
                onChanged: (value) {
                  if (value.length == 6) {
                    _searchForStudent(value);
                  } else {
                    setState(() {
                      _foundStudent = null;
                    });
                  }
                },
              ),

              const SizedBox(height: 24),

              // Found Student Card
              if (_foundStudent != null) _buildFoundStudentCard(),

              const SizedBox(height: 20),

              // المجموعات — اختيار متعدد واختياري
              GroupMultiSelect(
                teacherId: widget.teacherId,
                selected: _selectedGroups,
                onChanged: (groups) => setState(() => _selectedGroups = groups),
              ),

              const SizedBox(height: 32),

              // Link Button
              ElevatedButton(
                onPressed:
                    (_isLoading || _foundStudent == null) ? null : _handleLink,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  disabledBackgroundColor: Colors.grey[300],
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: AppColors.primary, strokeWidth: 2),
                      )
                    : const Text(
                        'ربط الطالب',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFoundStudentCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.green[300]!, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle,
                    size: 32,
                    color: Colors.green[700],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'تم العثور على الطالب',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'سيتم ربطه بحسابك',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            _buildInfoRow('الاسم', _foundStudent!.name),
            const SizedBox(height: 12),
            _buildInfoRow('الكود', _foundStudent!.studentCode),
            if (_foundStudent!.phone.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildInfoRow('التليفون', _foundStudent!.phone),
            ],
            if (_foundStudent!.grade.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildInfoRow('الصف', _foundStudent!.grade),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _searchForStudent(String code) async {
    if (code.length != 6) return;

    setState(() {
      _isSearching = true;
      _foundStudent = null;
    });

    try {
      // Search for student by code in Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('studentCode', isEqualTo: code)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isNotEmpty) {
        final student = StudentModel.fromFirestore(snapshot.docs.first);

        setState(() {
          _foundStudent = student;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم العثور على الطالب'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        setState(() {
          _foundStudent = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ لم يتم العثور على طالب بهذا الكود'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ في البحث: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _handleLink() async {
    if (!_formKey.currentState!.validate() || _foundStudent == null) return;

    setState(() => _isLoading = true);

    try {
      // بنحفظ مجموعات الطالب للمدرس ده: رابط لكل مجموعة مختارة، أو رابط
      // واحد من غير مجموعة. لو كان مربوط قبل كده بمجموعة تانية، المجموعات
      // القديمة اللي مش مختارة بتتشال بدل ما تفضل مكررة.
      await saveStudentGroups(
        teacherId: widget.teacherId,
        studentId: _foundStudent!.id,
        studentName: _foundStudent!.name,
        studentPhone: _foundStudent!.phone,
        studentGrade: _foundStudent!.grade,
        studentCode: _foundStudent!.studentCode,
        groups: _selectedGroups,
      );

      if (!mounted) return;

      Navigator.pop(context, _foundStudent);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم ربط الطالب بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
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
