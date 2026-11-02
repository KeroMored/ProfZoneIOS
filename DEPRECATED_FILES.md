# Deprecated Files - ملفات قديمة غير مستخدمة

بعد التحديث لنظام Google Authentication، الملفات التالية لم تعد مستخدمة:

## ملفات للحذف أو التعطيل:

### 1. `lib/features/auth/presentation/screens/forgot_password_screen.dart`
- **السبب**: لا نستخدم Email/Password authentication
- **الحل**: احذف الملف
- **البديل**: Google Sign-In يدير كلمات المرور تلقائياً

### 2. `lib/features/auth/presentation/widgets/login_form.dart`
- **السبب**: تم استبداله بزر Google Sign-In في `login_screen.dart`
- **الحل**: احذف الملف
- **البديل**: استخدم `login_screen.dart` المحدث

### 3. `lib/features/auth/presentation/widgets/register_form.dart`
- **السبب**: المدرسون لا يسجلون أنفسهم - الأدمن فقط يضيفهم
- **الحل**: احذف الملف
- **البديل**: استخدم Admin Dashboard لإضافة مدرسين

### 4. `lib/features/auth/presentation/screens/register_screen.dart` (إن وُجد)
- **السبب**: لا نحتاج صفحة تسجيل
- **الحل**: احذف الملف أو عطّل الـ route

## Commands to Delete (Optional):

```bash
# PowerShell
Remove-Item "w:\projects\mallawistudy\lib\features\auth\presentation\screens\forgot_password_screen.dart"
Remove-Item "w:\projects\mallawistudy\lib\features\auth\presentation\widgets\login_form.dart"
Remove-Item "w:\projects\mallawistudy\lib\features\auth\presentation\widgets\register_form.dart"
```

## Routes to Remove from `app_router.dart`:

```dart
// Remove these routes:
- /forgot-password
- /register
```

## ملاحظات:
- هذه الملفات موجودة في المشروع لكنها لا تُستخدم بعد الآن
- لن تؤثر على عمل التطبيق إذا تُركت (لكنها ستظهر errors في التحليل)
- يُفضل حذفها للحفاظ على نظافة الكود
