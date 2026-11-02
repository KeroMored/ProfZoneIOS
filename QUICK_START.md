# 🚀 Quick Start Guide - دليل البدء السريع

## خطوتين فقط للتشغيل:

### 1️⃣ إضافة Admin Route:
افتح `lib/config/routes/app_router.dart` وأضف:
```dart
import '../../../features/admin/presentation/screens/admin_dashboard_screen.dart';

// في قائمة الـ routes:
GoRoute(
  path: '/admin-dashboard',
  builder: (context, state) => const AdminDashboardScreen(),
),
```

### 2️⃣ تكوين Google Sign-In في Firebase:

#### أ. Firebase Console:
```
1. افتح https://console.firebase.google.com
2. اختر مشروعك
3. Authentication → Sign-in Methods
4. فعّل "Google"
5. Save
```

#### ب. Android SHA Fingerprints:
```powershell
cd android
.\gradlew signingReport
# انسخ SHA-1 و SHA-256
```

```
1. في Firebase Console
2. Project Settings → Your apps → Android app
3. Add fingerprint
4. الصق SHA-1
5. الصق SHA-256
6. Save
```

#### ج. حمّل google-services.json الجديد:
```
1. في نفس الصفحة
2. Download google-services.json
3. ضعه في android/app/
```

### 3️⃣ Run!
```powershell
flutter clean
flutter pub get
flutter run
```

---

## ✅ اختبار سريع (دقيقتين):

### 1. Admin Login:
```
افتح التطبيق → اضغط "تسجيل الدخول بحساب جوجل" → اختر kerolesmored@gmail.com
```
✅ **المتوقع**: تدخل Admin Dashboard

### 2. Add Teacher:
```
اضغط زر + في الأسفل → أدخل بيانات مدرس → اضغط "إضافة المدرس"
```
✅ **المتوقع**: المدرس يظهر في القائمة

### 3. Teacher Login:
```
سجل خروج → اضغط "تسجيل الدخول بحساب جوجل" → اختر حساب المدرس
```
✅ **المتوقع**: تدخل Teacher Dashboard

---

## 🆘 حل المشاكل الشائعة:

### ❌ Google Sign-In لا يعمل:
```powershell
flutter clean
flutter pub get
cd android
.\gradlew clean
cd ..
flutter run
```

### ❌ Admin لا يدخل للـ Dashboard:
- تأكد من إضافة route `/admin-dashboard`
- تأكد من إيميل الأدمن: `kerolesmored@gmail.com`

### ❌ Teacher لا يستطيع الدخول:
- تأكد من إضافته من Admin Dashboard أولاً
- تأكد من نفس الإيميل المستخدم

---

## 📱 Build APK:
```powershell
flutter build apk --release
```
الملف: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📚 للتفاصيل الكاملة:
- `SUMMARY_AR.md` - ملخص بالعربي
- `NEXT_STEPS.md` - خطوات تفصيلية
- `GOOGLE_AUTH_IMPLEMENTATION.md` - شرح تقني كامل

---

**That's it! 🎉**
