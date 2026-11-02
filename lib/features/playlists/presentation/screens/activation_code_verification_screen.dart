// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../data/models/playlist_subscription_model.dart';

class ActivationCodeVerificationScreen extends StatefulWidget {
  final String playlistId;
  final String playlistTitle;
  final String teacherId;
  final String? teacherName;
  final String? teacherPhotoUrl;

  const ActivationCodeVerificationScreen({
    super.key,
    required this.playlistId,
    required this.playlistTitle,
    required this.teacherId,
    this.teacherName,
    this.teacherPhotoUrl,
  });

  @override
  State<ActivationCodeVerificationScreen> createState() =>
      _ActivationCodeVerificationScreenState();
}

class _ActivationCodeVerificationScreenState
    extends State<ActivationCodeVerificationScreen> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _errorMessage;
  int _remainingAttempts = 5;
  DateTime? _lockedUntil;
  bool _isLocked = false;

  // ✅ مفتاح التخزين المحلي (local storage key)
  String get _lockKey => 'activation_lock_${widget.playlistId}_${widget.teacherId}';
  String get _attemptsKey => 'activation_attempts_${widget.playlistId}_${widget.teacherId}';

  @override
  void initState() {
    super.initState();
    _checkLocalLockStatus(); // ✅ فحص القفل المحلي عند فتح الشاشة
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  /// ✅ فحص حالة القفل المحلي (Local Storage) عند فتح الصفحة
  Future<void> _checkLocalLockStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // 1. فحص إذا كان مقفول محلياً
      final lockTimestamp = prefs.getInt(_lockKey);
      if (lockTimestamp != null) {
        final lockedUntil = DateTime.fromMillisecondsSinceEpoch(lockTimestamp);
        
        if (lockedUntil.isAfter(DateTime.now())) {
          // ✅ لسة مقفول! قفل الـ UI
          setState(() {
            _isLocked = true;
            _lockedUntil = lockedUntil;
          });
          return; // ✅ خروج مباشر
        } else {
          // ✅ القفل انتهى - حذف البيانات القديمة وإعادة ضبط المحاولات
          await prefs.remove(_lockKey);
          await prefs.remove(_attemptsKey);
          setState(() {
            _remainingAttempts = 5;
          });
        }
      }
      
      // 2. قراءة المحاولات المتبقية
      final attempts = prefs.getInt(_attemptsKey) ?? 5;
      setState(() {
        _remainingAttempts = attempts;
      });
      
    } catch (e) {
      print('Error checking local lock status: $e');
    }
  }

  Future<Map<String, String>> _getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    String deviceId = '';
    String deviceModel = '';
    String deviceOS = '';

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id; // Android ID
        deviceModel = '${androidInfo.brand} ${androidInfo.model}';
        deviceOS = 'Android ${androidInfo.version.release}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? '';
        deviceModel = iosInfo.model;
        deviceOS = 'iOS ${iosInfo.systemVersion}';
      } else if (Platform.isWindows) {
        final windowsInfo = await deviceInfo.windowsInfo;
        deviceId = windowsInfo.deviceId;
        deviceModel = windowsInfo.computerName;
        deviceOS = 'Windows';
      } else if (Platform.isMacOS) {
        final macInfo = await deviceInfo.macOsInfo;
        deviceId = macInfo.systemGUID ?? '';
        deviceModel = macInfo.model;
        deviceOS = 'macOS';
      } else if (Platform.isLinux) {
        final linuxInfo = await deviceInfo.linuxInfo;
        deviceId = linuxInfo.machineId ?? '';
        deviceModel = linuxInfo.name;
        deviceOS = 'Linux';
      }
    } catch (e) {
      print('Error getting device info: $e');
      deviceId = 'unknown';
      deviceModel = 'Unknown Device';
      deviceOS = 'Unknown OS';
    }

    return {
      'deviceId': deviceId,
      'deviceModel': deviceModel,
      'deviceOS': deviceOS,
    };
  }

  Future<void> _verifyActivationCode() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final code = _codeController.text.trim().toUpperCase();
      final deviceInfo = await _getDeviceInfo();
      final deviceId = deviceInfo['deviceId']!;

      // البحث عن الاشتراك بالكود
      final subscriptionsQuery = await FirebaseFirestore.instance
          .collection('playlist_subscriptions')
          .where('playlistId', isEqualTo: widget.playlistId)
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('activationCode', isEqualTo: code)
          .limit(1)
          .get();

      if (subscriptionsQuery.docs.isEmpty) {
        // ❌ كود غير صحيح - تقليل المحاولات المتبقية
        final newAttempts = _remainingAttempts - 1;
        final prefs = await SharedPreferences.getInstance();
        
        setState(() {
          _remainingAttempts = newAttempts;
          _errorMessage = 'كود التفعيل غير صحيح';
          _isLoading = false;
        });

        // ✅ حفظ المحاولات المتبقية محلياً
        await prefs.setInt(_attemptsKey, newAttempts);

        // ✅ لو خلصت المحاولات → قفل 30 دقيقة
        if (newAttempts <= 0) {
          final lockUntil = DateTime.now().add(const Duration(minutes: 30));
          await prefs.setInt(_lockKey, lockUntil.millisecondsSinceEpoch);
          
          setState(() {
            _isLocked = true;
            _lockedUntil = lockUntil;
          });
          
          _showMaxAttemptsDialog();
        }
        return;
      }

      final subscriptionDoc = subscriptionsQuery.docs.first;
      final subscription =
          PlaylistSubscriptionModel.fromFirestore(subscriptionDoc);

      // التحقق من حالة الاشتراك
      if (subscription.status != SubscriptionStatus.active) {
        setState(() {
          _errorMessage = subscription.status == SubscriptionStatus.disabled
              ? 'هذا الاشتراك معطل من قبل المدرس'
              : 'هذا الاشتراك غير نشط';
          _isLoading = false;
        });
        return;
      }

      if (!subscription.isActive) {
        setState(() {
          _errorMessage = 'هذا الاشتراك معطل';
          _isLoading = false;
        });
        return;
      }

      // ✅ التحقق من Rate Limiting (نص ساعة قفل)
      if (subscription.lockedUntil != null &&
          subscription.lockedUntil!.isAfter(DateTime.now())) {
        final remainingMinutes =
            subscription.lockedUntil!.difference(DateTime.now()).inMinutes;
        final remainingSeconds =
            subscription.lockedUntil!.difference(DateTime.now()).inSeconds % 60;
        
        setState(() {
          _errorMessage =
              '⏰ تم قفل هذا الكود مؤقتاً\n\n'
              'بسبب المحاولات الفاشلة المتكررة.\n\n'
              'الوقت المتبقي: $remainingMinutes دقيقة و $remainingSeconds ثانية';
          _isLoading = false;
        });
        return;
      }

      // التحقق من ربط الجهاز
      if (subscription.deviceId != null && subscription.deviceId!.isNotEmpty) {
        // الكود مربوط بجهاز بالفعل
        if (subscription.deviceId != deviceId) {
          // جهاز مختلف - زيادة Failed Attempts
          final newFailedAttempts = subscription.failedAttempts + 1;

          // ✅ قفل نص ساعة بعد 5 محاولات فاشلة
          await subscriptionDoc.reference.update({
            'failedAttempts': newFailedAttempts,
            if (newFailedAttempts >= 5)
              'lockedUntil': DateTime.now().add(const Duration(minutes: 30)), // ✅ نص ساعة
          });

          setState(() {
            if (newFailedAttempts >= 5) {
              _errorMessage =
                  '⛔ هذا الكود مرتبط بجهاز آخر!\n\n'
                  'تم قفل الكود لمدة 30 دقيقة بسبب المحاولات المتكررة.\n\n'
                  'جهاز التفعيل: ${subscription.deviceModel}';
            } else {
              _errorMessage =
                  '⛔ هذا الكود مرتبط بجهاز آخر ولا يمكن استخدامه!\n\n'
                  'جهاز التفعيل: ${subscription.deviceModel}\n'
                  'المحاولات الفاشلة: $newFailedAttempts من 5';
            }
            _isLoading = false;
          });
          return;
        } else {
          // ✅ نفس الجهاز - نجح! إعادة ضبط المحاولات
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_attemptsKey);
          await prefs.remove(_lockKey);
          
          _showSuccessAndNavigate();
        }
      } else {
        // أول مرة يتم تفعيل الكود - ربط الجهاز
        await subscriptionDoc.reference.update({
          'deviceId': deviceId,
          'deviceModel': deviceInfo['deviceModel'],
          'deviceOS': deviceInfo['deviceOS'],
          'activatedAt': FieldValue.serverTimestamp(),
          'failedAttempts': 0,
        });

        // ✅ نجح! إعادة ضبط المحاولات
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_attemptsKey);
        await prefs.remove(_lockKey);

        _showSuccessAndNavigate();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'حدث خطأ أثناء التحقق من الكود: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _showSuccessAndNavigate() {
    setState(() {
      _isLoading = false;
    });

    // إظهار رسالة نجاح
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ تم تفعيل الاشتراك بنجاح!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    // العودة للصفحة السابقة مع نتيجة النجاح
    Navigator.of(context).pop(true);
  }

  void _showMaxAttemptsDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'تم تجاوز عدد المحاولات',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: const Text(
          'لقد استنفذت جميع المحاولات المتاحة (5 محاولات).\n\n'
          '⏰ سيتم تعطيل المحاولات لمدة 30 دقيقة.\n\n'
          'يمكنك المحاولة مرة أخرى بعد انتهاء هذه المدة.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // إغلاق الـ dialog
              Navigator.of(context).pop(); // العودة للشاشة السابقة
            },
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          'تفعيل الاشتراك',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ✅ صورة المدرس أو أيقونة القفل
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.3),
                      width: 3,
                    ),
                  ),
                  child: ClipOval(
                    child: widget.teacherPhotoUrl != null && widget.teacherPhotoUrl!.isNotEmpty
                        ? Image.network(
                            widget.teacherPhotoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              // لو فشل تحميل الصورة، نعرض أيقونة القفل
                              return const Icon(
                                Icons.lock_open,
                                size: 64,
                                color: Colors.blue,
                              );
                            },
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
                        : const Icon(
                            Icons.lock_open,
                            size: 64,
                            color: Colors.blue,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // اسم المدرس (إذا كان متوفر)
              if (widget.teacherName != null && widget.teacherName!.isNotEmpty) ...[
                Text(
                  widget.teacherName!,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[800],
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],

              // العنوان
              Text(
                'تفعيل الاشتراك في',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                widget.playlistTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // حقل إدخال الكود
              TextFormField(
                controller: _codeController,
                enabled: !_isLocked, // ✅ قفل عند القفل
                decoration: InputDecoration(
                  labelText: 'كود التفعيل',
                  hintText: _isLocked 
                      ? 'مقفول مؤقتاً' 
                      : 'أدخل كود التفعيل المكون من 8 أحرف',
                  prefixIcon: Icon(
                    _isLocked ? Icons.lock : Icons.vpn_key,
                    color: _isLocked ? Colors.red : null,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: _isLocked ? Colors.grey[200] : Colors.grey[50],
                ),
                textCapitalization: TextCapitalization.characters,
                maxLength: 8,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    return newValue.copyWith(
                      text: newValue.text.toUpperCase(),
                    );
                  }),
                ],
                validator: (value) {
                  if (_isLocked) return null; // ✅ تخطي validation عند القفل
                  if (value == null || value.trim().isEmpty) {
                    return 'الرجاء إدخال كود التفعيل';
                  }
                  if (value.trim().length != 8) {
                    return 'كود التفعيل يجب أن يكون 8 أحرف';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),

              // ✅ عرض رسالة القفل
              if (_isLocked && _lockedUntil != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lock_clock,
                            color: Colors.red,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'تم قفل المحاولات مؤقتاً',
                              style: TextStyle(
                                color: Colors.red[700],
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'بسبب المحاولات الفاشلة المتكررة، تم تعطيل التفعيل مؤقتاً.',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      StreamBuilder(
                        stream: Stream.periodic(const Duration(seconds: 1)),
                        builder: (context, snapshot) {
                          final remaining = _lockedUntil!.difference(DateTime.now());
                          if (remaining.isNegative) {
                            // انتهى القفل - إعادة تحميل
                            Future.microtask(() {
                              setState(() {
                                _isLocked = false;
                                _lockedUntil = null;
                              });
                            });
                            return const SizedBox.shrink();
                          }
                          final minutes = remaining.inMinutes;
                          final seconds = remaining.inSeconds % 60;
                          return Text(
                            '⏰ الوقت المتبقي: $minutes:${seconds.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: Colors.red[900],
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

              // عرض المحاولات المتبقية
              if (!_isLocked && _remainingAttempts < 5)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _remainingAttempts <= 2
                        ? Colors.red.withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _remainingAttempts <= 2
                          ? Colors.red.withValues(alpha: 0.3)
                          : Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: _remainingAttempts <= 2
                            ? Colors.red
                            : Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'المحاولات المتبقية: $_remainingAttempts من 5',
                        style: TextStyle(
                          color: _remainingAttempts <= 2
                              ? Colors.red[700]
                              : Colors.orange[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

              // رسالة الخطأ
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // زر التفعيل
              ElevatedButton(
                onPressed: (_isLoading || _remainingAttempts <= 0 || _isLocked) // ✅ قفل عند القفل
                    ? null
                    : _verifyActivationCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isLocked ? Colors.grey : Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  disabledBackgroundColor: Colors.grey[300],
                  disabledForegroundColor: Colors.grey[600],
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        _isLocked ? '🔒 مقفول' : 'تفعيل الاشتراك',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: 16),

              // ملاحظة مهمة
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
                        Icon(
                          Icons.info_outline,
                          color: Colors.blue[700],
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'ملاحظة مهمة',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• كود التفعيل يعمل على جهاز واحد فقط\n'
                      '• لديك 5 محاولات لإدخال الكود الصحيح\n'
                      '• في حالة نفاد المحاولات، تواصل مع المدرس',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 12,
                        height: 1.5,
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
}

