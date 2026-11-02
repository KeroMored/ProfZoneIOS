# دليل استخدام Device Preview

## ✅ تم تثبيت Device Preview بنجاح!

### ما هو Device Preview؟
أداة تسمح لك بمعاينة التطبيق على أحجام شاشات مختلفة (موبايل، تابلت، iPad، إلخ) بدون الحاجة لأجهزة حقيقية.

## كيفية الاستخدام

### 1. تشغيل التطبيق
```bash
flutter run
```

### 2. واجهة Device Preview
عند تشغيل التطبيق، ستظهر واجهة Device Preview:
- **على اليسار**: قائمة بالأجهزة المختلفة (iPhone, iPad, Samsung, Pixel, إلخ)
- **في المنتصف**: معاينة التطبيق على الجهاز المختار
- **في الأعلى**: أدوات التحكم (تدوير الشاشة، لغة، إلخ)

### 3. تجربة أجهزة مختلفة
اضغط على أي جهاز من القائمة لمشاهدة التطبيق عليه:
- **📱 موبايل**: iPhone 13, Samsung Galaxy S21, Pixel 5
- **📱 تابلت**: iPad Pro, Samsung Galaxy Tab
- **💻 Desktop**: Web browser sizes

### 4. ميزات إضافية
- **تدوير الشاشة**: اضغط على أيقونة التدوير 🔄
- **Screenshot**: التقاط صورة للشاشة 📷
- **Dark Mode**: تجربة الوضع الليلي 🌙

## تعطيل Device Preview

لتعطيل Device Preview والعودة للوضع العادي:

1. افتح ملف `lib/main.dart`
2. غير السطر:
```dart
enabled: true, // غيرها لـ false
```
إلى:
```dart
enabled: false, // تم تعطيل Device Preview
```

أو احذف الـ DevicePreview wrapper بالكامل.

## نصائح مهمة

### ✅ استخدم Device Preview في:
- مرحلة التطوير لاختبار الـ responsive design
- قبل نشر التطبيق للتأكد من التوافق مع جميع الأجهزة
- عند تصميم واجهات جديدة

### ⚠️ لا تنسى:
- تعطيل Device Preview قبل بناء الـ APK/IPA النهائي
- Device Preview يستهلك موارد أكثر في وضع الـ development
- بعض الميزات قد لا تعمل بشكل صحيح في الـ preview (مثل الكاميرا، GPS)

## مشاكل شائعة

### المشكلة: التطبيق بطيء جداً
**الحل**: 
- استخدم Device Preview فقط عند الحاجة
- عطّله في `main.dart` بتغيير `enabled: false`

### المشكلة: الشاشة مقلوبة أو معكوسة
**الحل**: 
- اضغط على أيقونة التدوير 🔄
- تأكد من أن الـ orientation صحيح

### المشكلة: بعض الميزات لا تعمل
**الحل**: 
- Device Preview هو simulator فقط
- بعض الميزات تحتاج جهاز حقيقي (كاميرا، GPS، إلخ)

## ملفات تم تعديلها

1. **pubspec.yaml**: تم إضافة `device_preview: ^1.2.0`
2. **lib/main.dart**: تم إضافة DevicePreview wrapper

## إزالة Device Preview (إذا أردت)

1. احذف السطر من `pubspec.yaml`:
```yaml
device_preview: ^1.2.0
```

2. احذف الـ import من `lib/main.dart`:
```dart
import 'package:device_preview/device_preview.dart';
```

3. أعد `runApp()` للشكل العادي:
```dart
runApp(const ProfZoneApp());
```

4. احذف `DevicePreview.locale` و `DevicePreview.appBuilder` من MaterialApp

5. نفذ:
```bash
flutter pub get
```

---

**استمتع بتجربة التطبيق على جميع الأجهزة! 📱📱💻**
