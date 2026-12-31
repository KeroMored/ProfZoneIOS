// ignore_for_file: use_build_context_synchronously, deprecated_member_use, avoid_print

import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../data/models/playlist_model.dart';
import 'activation_code_verification_screen.dart';
import '../../../auth/data/models/user_model.dart';

/// شاشة طلب الاشتراك في البلاي ليست المدفوعة
class PlaylistSubscriptionRequestScreen extends StatefulWidget {
  final PlaylistModel playlist;
  final String teacherName;

  const PlaylistSubscriptionRequestScreen({
    super.key,
    required this.playlist,
    required this.teacherName,
  });

  @override
  State<PlaylistSubscriptionRequestScreen> createState() =>
      _PlaylistSubscriptionRequestScreenState();
}

class _PlaylistSubscriptionRequestScreenState
    extends State<PlaylistSubscriptionRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _activationCodeController = TextEditingController();

  File? _receiptImage;
  bool _isSubmitting = false;
  bool _isLoading = true;
  UserModel? _teacherData;

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  Future<void> _loadTeacherData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.playlist.teacherId)
          .get();
      
      if (doc.exists && mounted) {
        setState(() {
          _teacherData = UserModel.fromFirestore(doc);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading teacher data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _sendNotificationToTeacher() async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': widget.playlist.teacherId,
        'type': 'subscription_request',
        'title': 'طلب اشتراك جديد',
        'body': '${_nameController.text.trim()} قدم طلب اشتراك في "${widget.playlist.title}"',
        'data': {
          'playlistId': widget.playlist.id,
          'playlistTitle': widget.playlist.title,
          'subscriberName': _nameController.text.trim(),
          'subscriberPhone': _phoneController.text.trim(),
        },
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending notification: $e');
      // لا نوقف العملية إذا فشل إرسال الإشعار
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _activationCodeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _receiptImage = File(image.path);
        });
      }
    } catch (e) {
      _showError('فشل اختيار الصورة: $e');
    }
  }

  Future<void> _submitSubscriptionRequest() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_receiptImage == null) {
      _showError('يرجى رفع صورة إيصال الدفع');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // 1. رفع صورة الإيصال إلى Firebase Storage
      final fileName = 'subscription_receipts/${widget.playlist.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef = FirebaseStorage.instance.ref().child(fileName);
      final uploadTask = await storageRef.putFile(_receiptImage!);
      final receiptUrl = await uploadTask.ref.getDownloadURL();

      // 2. إنشاء طلب الاشتراك في Firestore
      final subscriptionData = {
        'teacherId': widget.playlist.teacherId,
        'playlistId': widget.playlist.id,
        'playlistTitle': widget.playlist.title,
        'price': widget.playlist.price ?? 0,
        'subscriberName': _nameController.text.trim(),
        'subscriberPhone': _phoneController.text.trim(),
        'paymentReceiptUrl': receiptUrl,
        'submittedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'isActive': false,
        'failedAttempts': 0,
      };

      await FirebaseFirestore.instance
          .collection('playlist_subscriptions')
          .add(subscriptionData);

      // 3. إرسال إشعار للمدرس
      await _sendNotificationToTeacher();

      if (mounted) {
        // إظهار رسالة نجاح
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.check_circle, color: Colors.green, size: 32),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('تم إرسال الطلب!', style: TextStyle(fontSize: 18)),
                ),
              ],
            ),
            content: const Text(
              'تم إرسال طلب الاشتراك بنجاح.\n\n'
              'سيتم مراجعته من قبل المدرس وإرسال كود التفعيل إليك قريباً.',
              style: TextStyle(fontSize: 15, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back to playlists
                },
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      _showError('حدث خطأ أثناء إرسال الطلب: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: StudentPageHeader.height,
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
        title: StudentPageHeader(
          title: 'طلب اشتراك',
          subtitle: widget.playlist.title,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Playlist Info Card
              Card(
                elevation: 0,
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.video_library_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.playlist.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: StudentUi.sectionTitle,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  widget.teacherName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: StudentUi.meta,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color:
                              AppColors.secondaryDeep.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.payments_rounded,
                              color: AppColors.secondaryDeep,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${widget.playlist.price?.toStringAsFixed(0) ?? '0'} جنيه',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondaryDeep,
                                height: 1.2,
                              ),
                            ),
                            const Spacer(),
                            Text('سعر الاشتراك', style: StudentUi.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Payment Methods Card
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Card(
                  elevation: 0,
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const StudentSectionHeader('طرق الدفع'),
                        const SizedBox(height: 10),
                        
                        // InstaPay
                        _buildPaymentMethod(
                          'InstaPay',
                          _teacherData?.instapayNumber,
                          Colors.purple[600]!,
                        ),
                        
                        const SizedBox(height: 10),
                        // Orange Cash
                        _buildPaymentMethod(
                          'Orange Cash',
                          _teacherData?.orangeCashNumber,
                          Colors.orange[700]!,
                        ),
                        
                        const SizedBox(height: 10),
                        // Vodafone Cash
                        _buildPaymentMethod(
                          'Vodafone Cash',
                          _teacherData?.vodafoneCashNumber,
                          Colors.red[700]!,
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 14),

              // Subscription Form
              Card(
                elevation: 0,
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StudentSectionHeader('بيانات الاشتراك'),
                      const SizedBox(height: 12),

                      // Name Field
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'الاسم الثلاثي *',
                          hintText: 'مثال: أحمد محمد علي',
                          prefixIcon: const Icon(Icons.person_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال الاسم';
                          }
                          final parts = value.trim().split(' ');
                          if (parts.length < 3) {
                            return 'يرجى إدخال الاسم الثلاثي كاملاً';
                          }
                          return null;
                        },
                        textInputAction: TextInputAction.next,
                      ),

                      const SizedBox(height: 16),

                      // Phone Field
                      TextFormField(
                        controller: _phoneController,
                        decoration: InputDecoration(
                          labelText: 'رقم الهاتف *',
                          hintText: '01xxxxxxxxx',
                          prefixIcon: const Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال رقم الهاتف';
                          }
                          if (value.trim().length < 11) {
                            return 'رقم الهاتف غير صحيح';
                          }
                          return null;
                        },
                        textInputAction: TextInputAction.done,
                      ),

                      const SizedBox(height: 16),

                      // Receipt Upload
                      InkWell(
                        onTap: _pickImage,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _receiptImage != null
                                  ? Colors.green
                                  : Colors.grey[300]!,
                              width: 2,
                            ),
                          ),
                          child: _receiptImage != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    _receiptImage!,
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.cloud_upload_outlined,
                                      size: 48,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'اضغط لرفع صورة إيصال الدفع',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      if (_receiptImage != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 16),
                            const SizedBox(width: 4),
                            const Text(
                              'تم اختيار الصورة',
                              style: TextStyle(color: Colors.green, fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _pickImage,
                              child: const Text('تغيير', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
/* 
              // OR Divider
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey[400])),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'أو',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.grey[400])),
                ],
              ),

              const SizedBox(height: 16),

              // Activation Code Section
              Card(
                elevation: 0,
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.vpn_key, color: AppColors.primary),
                          const SizedBox(width: 8),
                          const Text(
                            'عندك كود تفعيل؟',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _activationCodeController,
                        decoration: InputDecoration(
                          labelText: 'كود التفعيل',
                          hintText: 'ABC12345',
                          prefixIcon: const Icon(Icons.qr_code),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        textCapitalization: TextCapitalization.characters,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'إذا حصلت على كود التفعيل من المدرس، أدخله هنا مباشرة',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Submit Button */
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitSubscriptionRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'إرسال الطلب',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),

              const SizedBox(height: 16),

              // OR Divider
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey[300])),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'أو',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.grey[300])),
                ],
              ),

              const SizedBox(height: 16),

              // Activation Code Button
              OutlinedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ActivationCodeVerificationScreen(
                        playlistId: widget.playlist.id,
                        playlistTitle: widget.playlist.title,
                        teacherId: widget.playlist.teacherId,
                      ),
                    ),
                  );
                  
                  // إذا تم التفعيل بنجاح، نرجع للصفحة السابقة
                  if (result == true && mounted) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.vpn_key),
                label: const Text(
                  'لديك كود تفعيل؟ أدخله هنا',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.primary, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[300]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 20, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'سيتم مراجعة طلبك وإرسال كود التفعيل إليك خلال 24 ساعة',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[900],
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethod(String method, String? number, Color color) {
    final bool isAvailable = number != null && number.isNotEmpty;
    
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.account_balance_wallet_rounded,
            color: color,
            size: 17,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                method,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: AppColors.textPrimary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              if (isAvailable)
                Text(
                  number,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                )
              else
                Text(
                  'وسيلة الدفع غير متاحة',
                  style: StudentUi.caption.copyWith(
                    color: AppColors.error,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ),
        if (isAvailable)
          IconButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: number));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم نسخ الرقم: $number'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: Icon(Icons.copy_rounded, color: color, size: 17),
            tooltip: 'نسخ الرقم',
          ),
      ],
    );
  }
}

