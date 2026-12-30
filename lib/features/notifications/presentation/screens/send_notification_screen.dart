import 'package:flutter/material.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/notification_model.dart';

class SendNotificationScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const SendNotificationScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<SendNotificationScreen> createState() => _SendNotificationScreenState();
}

class _SendNotificationScreenState extends State<SendNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bodyController = TextEditingController();

  String _targetType = 'my_students';
  bool _isSending = false;

  @override
  void dispose() {
    _bodyController.dispose();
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
        title: const Text(
          'إشعار جديد',
          style: TextStyle(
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Info Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: TeacherUi.tint(AppColors.primary),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'سيتم إرسال الإشعار باسمك: "${widget.teacherName}"',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Target Type Selection
            const TeacherSectionLabel('إرسال إلى'),
            const SizedBox(height: 12),

            _buildTargetOption(
              value: 'my_students',
              title: 'طلابي فقط',
              subtitle: 'سيتم الإرسال لجميع طلابك المسجلين',
              icon: Icons.people,
              color: Colors.blue,
            ),

            const SizedBox(height: 12),

            _buildTargetOption(
              value: 'all_users',
              title: 'جميع المستخدمين',
              subtitle: 'سيتم الإرسال لكل مستخدمي التطبيق',
              icon: Icons.public,
              color: Colors.orange,
            ),

            const SizedBox(height: 24),

            // Message Body
            const Text(
              'محتوى الإشعار',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _bodyController,
              maxLines: 8,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'اكتب محتوى الإشعار هنا...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFFec8345),
                    width: 2,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'الرجاء كتابة محتوى الإشعار';
                }
                if (value.trim().length < 10) {
                  return 'محتوى الإشعار قصير جداً (10 أحرف على الأقل)';
                }
                return null;
              },
            ),

            const SizedBox(height: 32),

            // Send Button
            TeacherButton(
              label: _isSending ? 'جاري الإرسال...' : 'إرسال الإشعار',
              icon: Icons.send_rounded,
              loading: _isSending,
              onPressed: _isSending ? null : _sendNotification,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetOption({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _targetType == value;
    final selectionColor = AppColors.primary;

    return InkWell(
      onTap: () => setState(() => _targetType = value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.04)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.45)
                : AppColors.border,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            // Radio
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? selectionColor : AppColors.border,
                  width: 1.6,
                ),
                color: isSelected ? selectionColor : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 15,
                    )
                  : null,
            ),
            const SizedBox(width: 12),

            // Icon
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: TeacherUi.tint(color),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendNotification() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);

    try {
      debugPrint('📤 Starting notification send...');
      debugPrint('Teacher ID: ${widget.teacherId}');
      debugPrint('Teacher Name: ${widget.teacherName}');
      debugPrint('Target Type: $_targetType');
      debugPrint('Body: ${_bodyController.text.trim()}');

      final notification = NotificationModel(
        id: '', // Will be auto-generated
        senderId: widget.teacherId,
        senderName: widget.teacherName,
        senderRole: 'teacher',
        title: widget.teacherName, // Title is teacher name
        body: _bodyController.text.trim(),
        targetType: _targetType,
        sentAt: DateTime.now(),
        imageUrl: null, // TODO: Add app logo URL
      );

      debugPrint('📝 Notification model created');
      debugPrint('Model data: ${notification.toFirestore()}');

      // Save to Firestore - Cloud Function will handle sending
      final docRef = await FirebaseFirestore.instance
          .collection('notifications')
          .add(notification.toFirestore());

      debugPrint('✅ Notification saved to Firestore with ID: ${docRef.id}');

      // بنستنى نتيجة الإرسال الحقيقية من الدالة (كام جهاز استلم فعلاً)
      final result = await _waitForSendResult(docRef.id, _targetType);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.ok ? Colors.green : Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );

      // Go back
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('❌ Error sending notification: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ في الإرسال: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  /// بتقرا نتيجة الإرسال الحقيقية اللي الدالة بتكتبها على مستند الإشعار:
  /// كام جهاز كان مستهدف، كام واحد استلم، وكام طالب مالوش توكن خالص.
  Future<({bool ok, String message})> _waitForSendResult(
    String id,
    String targetType,
  ) async {
    final ref = FirebaseFirestore.instance.collection('notifications').doc(id);

    for (var attempt = 0; attempt < 6; attempt++) {
      await Future.delayed(const Duration(seconds: 2));
      try {
        final snap = await ref.get();
        final data = snap.data();
        if (data == null) continue;

        final status = data['deliveryStatus'] as String?;
        if (status == null) continue; // الدالة لسه مابدأتش

        final target = (data['targetCount'] ?? 0) as int;
        final sent = (data['successCount'] ?? 0) as int;
        final removed = (data['tokensRemoved'] ?? 0) as int;
        final studentCount = data['studentCount'] as int?;
        final reached = data['reachedStudentCount'] as int?;
        final unreached = data['unreachedCount'] as int?;

        if (status == 'no_recipients') {
          return (
            ok: false,
            message: targetType == 'my_students'
                ? 'مفيش ولا طالب من طلابك عنده جهاز مسجّل — اتأكد إنهم فتحوا التطبيق بعد التحديث'
                : 'مفيش أي جهاز مسجّل — مفيش حد هيتستلم',
          );
        }

        if (targetType == 'my_students' &&
            studentCount != null &&
            reached != null) {
          final parts = <String>['وصل لـ $reached من $studentCount طالب'];
          if ((unreached ?? 0) > 0) {
            parts.add('$unreached لسه ماتسجلوش (مافتحوش التطبيق بعد التحديث)');
          }
          if (sent > reached) {
            parts.add('$sent جهاز استلم');
          }
          if (removed > 0) {
            parts.add('اتشال $removed توكن قديم');
          }
          return (ok: reached > 0, message: parts.join(' — '));
        }

        if (sent > 0) {
          return (
            ok: true,
            message: 'تم الإرسال لـ $sent جهاز من $target'
                '${removed > 0 ? ' — اتشال $removed توكن قديم' : ''}'
          );
        }

        return (
          ok: false,
          message: 'الإرسال فشل — كان فيه $target جهاز ومحدش استلم'
        );
      } catch (_) {
        // نحاول تاني في اللفة اللي بعدها
      }
    }

    return (
      ok: true,
      message:
          'الإشعار اتحفظ، بس ماقدرناش نأكد الإرسال — راجع مستند الإشعار في فايرستور'
    );
  }

  void debugPrint(String message) {
    // ignore: avoid_print
    print('[SendNotification] $message');
  }
}
