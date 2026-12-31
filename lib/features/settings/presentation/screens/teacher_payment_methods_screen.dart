import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';

/// طرق الدفع بتاعة المدرس: الأرقام اللي الطالب بيحوّل عليها لما يطلب اشتراك
/// في فيديوهات الشرح.
///
/// الحقول التلاتة موجودة أصلاً على مستند المدرس في `users`
/// (`instapayNumber`, `orangeCashNumber`, `vodafoneCashNumber`)، الأدمن بيكتبها
/// وقت إنشاء المدرس، وصفحة طلب الاشتراك بتقراها من نفس المستند. الشاشة دي
/// بتخلي المدرس يكتبها بنفسه — نفس الأسماء بالحرف، مفيش حقول جديدة.
class TeacherPaymentMethodsScreen extends StatefulWidget {
  final String teacherId;

  const TeacherPaymentMethodsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<TeacherPaymentMethodsScreen> createState() =>
      _TeacherPaymentMethodsScreenState();
}

class _TeacherPaymentMethodsScreenState
    extends State<TeacherPaymentMethodsScreen> {
  final _instapayController = TextEditingController();
  final _orangeCashController = TextEditingController();
  final _vodafoneCashController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _instapayController.dispose();
    _orangeCashController.dispose();
    _vodafoneCashController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(FirebaseConstants.usersCollection)
          .doc(widget.teacherId)
          .get();
      final data = doc.data() ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _instapayController.text = (data['instapayNumber'] as String?) ?? '';
        _orangeCashController.text =
            (data['orangeCashNumber'] as String?) ?? '';
        _vodafoneCashController.text =
            (data['vodafoneCashNumber'] as String?) ?? '';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      String? clean(TextEditingController controller) {
        final value = controller.text.trim();
        return value.isEmpty ? null : value;
      }

      await FirebaseFirestore.instance
          .collection(FirebaseConstants.usersCollection)
          .doc(widget.teacherId)
          .update({
        'instapayNumber': clean(_instapayController),
        'orangeCashNumber': clean(_orangeCashController),
        'vodafoneCashNumber': clean(_vodafoneCashController),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ طرق الدفع'),
          backgroundColor: AppColors.accent,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('مش قادر أحفظ: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: TeacherPageHeader.height,
        titleSpacing: 0,
        leadingWidth: 60,
        leading: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: TeacherIconAction(
              icon: Icons.arrow_forward_rounded,
              tooltip: 'رجوع',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const TeacherPageHeader(
          title: 'طرق الدفع',
          subtitle: 'الأرقام اللي الطالب بيحوّل عليها',
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? TeacherEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'مش قادر أجيب بياناتك',
                  subtitle: _error!,
                  tone: TeacherTone.danger,
                  action: TeacherButton(
                    label: 'إعادة المحاولة',
                    icon: Icons.refresh_rounded,
                    expanded: false,
                    onPressed: () {
                      setState(() {
                        _isLoading = true;
                        _error = null;
                      });
                      _load();
                    },
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 18,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryDeep,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 7),
                              const Text(
                                'أرقام المحافظ',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Padding(
                            padding: EdgeInsetsDirectional.only(start: 25),
                            child: Text(
                              'كلها اختيارية — سيبه فاضي لو مش عايز تعرضه للطلاب.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ),
                          SizedBox(height: context.h(1.6)),
                          _field(
                            controller: _instapayController,
                            label: 'InstaPay',
                            hint: 'ahmed@instapay',
                            icon: Icons.account_balance_rounded,
                          ),
                          SizedBox(height: context.h(1.2)),
                          _field(
                            controller: _orangeCashController,
                            label: 'Orange Cash',
                            hint: '01012345678',
                            icon: Icons.phone_android_rounded,
                            keyboardType: TextInputType.phone,
                          ),
                          SizedBox(height: context.h(1.2)),
                          _field(
                            controller: _vodafoneCashController,
                            label: 'Vodafone Cash',
                            hint: '01012345678',
                            icon: Icons.phone_android_rounded,
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.h(2)),
                    TeacherButton(
                      label: 'حفظ طرق الدفع',
                      icon: Icons.check_rounded,
                      loading: _isSaving,
                      loadingLabel: 'بيحفظ…',
                      height: 52,
                      radius: 14,
                      onPressed: _save,
                    ),
                  ],
                ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType ?? TextInputType.text,
      textDirection: TextDirection.ltr,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 18, color: AppColors.primaryLight),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
