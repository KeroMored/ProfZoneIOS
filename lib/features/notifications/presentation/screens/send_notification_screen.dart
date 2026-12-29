import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFec8345),
        elevation: 0,
        title: const Text(
          'إرسال إشعار جديد',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blue[50]!,
                    Colors.blue[100]!,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.blue.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.info_outline,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'سيتم إرسال الإشعار باسمك: "${widget.teacherName}"',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue[900],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Target Type Selection
            const Text(
              'إرسال إلى',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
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
            ElevatedButton(
              onPressed: _isSending ? null : _sendNotification,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFec8345),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              ),
              child: _isSending
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'جاري الإرسال...',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.send, size: 24),
                        SizedBox(width: 12),
                        Text(
                          'إرسال الإشعار',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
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

  Widget _buildTargetOption({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _targetType == value;

    return InkWell(
      onTap: () => setState(() => _targetType = value),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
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
                  color: isSelected ? color : Colors.grey[400]!,
                  width: 2,
                ),
                color: isSelected ? color : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
            const SizedBox(width: 12),

            // Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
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
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : const Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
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
