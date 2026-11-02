# تعليمات إعداد وتشغيل التطبيق
## Setup Instructions for ProfZone App

## ⚠️ مشكلة Firebase الحالية / Current Firebase Issue

التطبيق حاليًا لا يعمل بسبب إعدادات Firebase غير صحيحة في ملف `lib/config/firebase_options.dart`. الملف يحتوي على قيم مؤقتة (placeholders) يجب استبدالها بالقيم الحقيقية من Firebase Console.

The app is currently not working because `lib/config/firebase_options.dart` contains placeholder values that need to be replaced with real values from Firebase Console.

---

## 🔧 الحل / Solution

### الطريقة 1: استخدام FlutterFire CLI (موصى بها / Recommended)

1. **تثبيت FlutterFire CLI:**
```bash
dart pub global activate flutterfire_cli
```

2. **تشغيل الأمر لإنشاء الملف تلقائيًا:**
```bash
flutterfire configure
```

3. **اتبع التعليمات:**
   - اختر مشروع Firebase الخاص بك
   - اختر المنصات (Android, iOS, Web)
   - سيتم إنشاء `firebase_options.dart` تلقائيًا بالقيم الصحيحة

---

### الطريقة 2: نسخ القيم يدويًا / Manual Configuration

1. **افتح Firebase Console:**
   - اذهب إلى: https://console.firebase.google.com
   - اختر مشروعك

2. **احصل على إعدادات Android:**
   - Project Settings > Your apps > Android app
   - انسخ القيم التالية:
     - `apiKey`
     - `appId`
     - `messagingSenderId`
     - `projectId`
     - `storageBucket`

3. **افتح الملف:**
   ```
   lib/config/firebase_options.dart
   ```

4. **استبدل القيم المؤقتة:**
   ```dart
   // ابحث عن:
   apiKey: 'YOUR_ANDROID_API_KEY',  // استبدل بـ API Key الحقيقي
   appId: 'YOUR_ANDROID_APP_ID',    // استبدل بـ App ID الحقيقي
   // ... وهكذا
   ```

---

## 🔒 أمان / Security

**مهم جدًا:** بعد إضافة القيم الحقيقية، أضف الملف إلى `.gitignore`:

```bash
echo "lib/config/firebase_options.dart" >> .gitignore
```

---

## ✅ التحقق من الإصلاح / Verify the Fix

بعد إصلاح إعدادات Firebase:

```bash
# 1. نظف المشروع
flutter clean

# 2. احصل على الحزم
flutter pub get

# 3. شغل التطبيق
flutter run
```

---

## 📱 تشغيل التطبيق / Running the App

### المتطلبات / Prerequisites:
- ✅ Flutter SDK مثبت
- ✅ Android Studio / VS Code
- ✅ جهاز Android أو محاكي
- ✅ إعدادات Firebase صحيحة

### الأوامر / Commands:

```bash
# تشغيل على جهاز متصل
flutter run

# تشغيل في وضع release
flutter run --release

# تشغيل مع اختيار الجهاز
flutter devices
flutter run -d <device-id>

# بناء APK
flutter build apk --release
```

---

## 🎯 الحسابات / Accounts

### حساب الأدمن / Admin Account:
- **Email:** kerolesmored@gmail.com
- **الوصول:** Google Sign-In فقط
- **الصلاحيات:**
  - إضافة مدرسين جدد
  - حذف مدرسين
  - عرض جميع المدرسين

### حسابات المدرسين / Teacher Accounts:
- **الوصول:** Google Sign-In (يجب أن يضيفهم الأدمن أولاً)
- **الصلاحيات:**
  - إدارة المجموعات
  - إدارة الطلاب
  - الحضور والواجبات
  - المدفوعات

---

## 🐛 استكشاف الأخطاء / Troubleshooting

### خطأ: "Failed to initialize Firebase"
**الحل:** اتبع الخطوات أعلاه لإصلاح `firebase_options.dart`

### خطأ: "Google Sign-In failed"
**الحل:**
1. تأكد من تفعيل Google Sign-In في Firebase Console
2. أضف SHA-1 fingerprint في Firebase Console:
   ```bash
   # احصل على SHA-1
   cd android
   ./gradlew signingReport
   ```

### خطأ: Build failed
**الحل:**
```bash
flutter clean
flutter pub get
flutter pub upgrade
flutter run
```

---

## 📋 الحالة الحالية / Current Status

### ✅ تم الإنجاز / Completed:
- [x] تصميم UI/UX بمعايير Material 3
- [x] نظام تسجيل دخول Google
- [x] نظام الأدمن لإدارة المدرسين
- [x] صفحة رئيسية عامة مع إعلانات المدرسين
- [x] لوحة تحكم المدرس
- [x] إصلاح جميع أخطاء الكود (compilation errors)
- [x] إضافة GroupStatus enum
- [x] تحديث GroupModel بجميع الحقول المطلوبة

### ⏳ قيد التطوير / In Progress:
- [ ] صفحة المجموعات للمدرس (Groups Screen)
- [ ] صفحة الطلاب للمدرس (Students Screen)
- [ ] صفحة الإعدادات (Settings Screen)
- [ ] استيراد/تصدير Excel
- [ ] صفحة التحليلات (Analytics)

### 🔧 يحتاج إصلاح / Needs Fix:
- [ ] إعدادات Firebase (`firebase_options.dart`)
- [ ] تنفيذ التنقل في Bottom Navigation Bar

---

## 📞 الدعم / Support

إذا واجهت أي مشاكل:
1. افحص الملف `TEACHER_SYSTEM_IMPLEMENTATION.md` للتفاصيل التقنية
2. تأكد من أن Firebase مُعد بشكل صحيح
3. تحقق من Logs:
   ```bash
   flutter run --verbose
   ```

---

## 🚀 الخطوات التالية / Next Steps

1. **أولاً:** إصلاح إعدادات Firebase
2. **ثانياً:** تشغيل التطبيق والتحقق من أن تسجيل الدخول يعمل
3. **ثالثاً:** تطوير صفحات المدرس (Groups, Students, Settings)
4. **رابعاً:** تنفيذ Excel import/export
5. **خامساً:** إضافة صفحة Analytics

---

تم التحديث: 21 يوليو 2026
Updated: July 21, 2026
