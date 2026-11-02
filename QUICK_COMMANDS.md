# ⚡ الأوامر السريعة - ProfZone Quick Commands

## 🚀 Development Commands

### التثبيت والإعداد
```bash
# تثبيت dependencies
flutter pub get

# تنظيف المشروع
flutter clean

# تحديث dependencies
flutter pub upgrade
```

### التشغيل
```bash
# تشغيل في Debug mode
flutter run

# تشغيل في Release mode
flutter run --release

# تشغيل على جهاز محدد
flutter run -d <device-id>

# عرض الأجهزة المتصلة
flutter devices
```

### Code Generation
```bash
# توليد الأيقونات
flutter pub run flutter_launcher_icons

# توليد splash screen
flutter pub run flutter_native_splash:create

# توليد الكود (*.g.dart files)
flutter pub run build_runner build --delete-conflicting-outputs
```

---

## 📦 Build Commands

### Android APK
```bash
# Build APK واحد لجميع architectures
flutter build apk --release

# Build APKs منفصلة لكل architecture (موصى به)
flutter build apk --release --split-per-abi

# Build APK محددة
flutter build apk --release --target-platform android-arm64
```

### Android App Bundle (للـ Google Play)
```bash
# Build App Bundle
flutter build appbundle --release

# Build مع obfuscation
flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info
```

### تثبيت APK مباشرة
```bash
# تثبيت على الجهاز المتصل
flutter install

# تثبيت release build
flutter install --release

# تثبيت APK محدد
adb install build\app\outputs\flutter-apk\app-release.apk
```

---

## 🔧 Maintenance Commands

### التحليل والاختبار
```bash
# تحليل الكود
flutter analyze

# تشغيل الاختبارات
flutter test

# تشغيل اختبارات محددة
flutter test test/features/auth/auth_test.dart

# تغطية الاختبارات (coverage)
flutter test --coverage
```

### التنسيق والتنظيف
```bash
# تنسيق الكود
dart format lib/

# إصلاح بعض المشاكل تلقائياً
dart fix --apply

# التحقق من dependencies غير المستخدمة
flutter pub deps
```

---

## 🔥 Firebase Commands

### Firebase CLI
```bash
# تسجيل الدخول
firebase login

# ربط المشروع
firebase use <project-id>

# نشر Firebase Rules
firebase deploy --only firestore:rules

# عرض logs
firebase firestore:logs
```

### FlutterFire CLI
```bash
# تكوين Firebase
flutterfire configure

# تحديث Firebase configs
flutterfire reconfigure
```

---

## 🐛 Debugging Commands

### Logs
```bash
# عرض logs Android
adb logcat

# عرض logs Flutter فقط
flutter logs

# مسح logs
adb logcat -c
```

### Performance
```bash
# تشغيل مع Observatory (للـ profiling)
flutter run --profile

# بناء profile build
flutter build apk --profile
```

### إصلاح المشاكل
```bash
# مسح build cache
flutter clean

# إعادة تثبيت dependencies
flutter pub cache repair

# إصلاح Gradle
cd android && .\gradlew clean

# مسح cache Gradle
cd android && .\gradlew cleanBuildCache
```

---

## 📱 Device Commands (ADB)

### معلومات الجهاز
```bash
# عرض الأجهزة المتصلة
adb devices

# معلومات الجهاز
adb shell getprop

# معلومات البطارية
adb shell dumpsys battery
```

### إدارة التطبيق
```bash
# تثبيت APK
adb install path/to/app.apk

# إلغاء تثبيت
adb uninstall com.mored.profzone

# مسح بيانات التطبيق
adb shell pm clear com.mored.profzone

# فتح التطبيق
adb shell am start -n com.mored.profzone/.MainActivity
```

### نقل الملفات
```bash
# نسخ من الجهاز للكمبيوتر
adb pull /sdcard/Download/file.txt .

# نسخ من الكمبيوتر للجهاز
adb push file.txt /sdcard/Download/
```

---

## 🔑 Keystore Commands

### إنشاء Keystore
```bash
cd android
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias profzone-key
```

### معلومات Keystore
```bash
# عرض معلومات keystore
keytool -list -v -keystore upload-keystore.jks

# التحقق من الـ SHA fingerprints
keytool -list -v -keystore upload-keystore.jks -alias profzone-key
```

---

## 📊 Size Analysis

```bash
# تحليل حجم التطبيق
flutter build apk --analyze-size

# تحليل حجم App Bundle
flutter build appbundle --analyze-size

# عرض dependency tree
flutter pub deps --style=tree
```

---

## 🎨 Assets Commands

### تحديث الأيقونات
```bash
# توليد أيقونات التطبيق
flutter pub run flutter_launcher_icons

# إنشاء adaptive icons لـ Android
flutter pub run flutter_launcher_icons:main -f flutter_launcher_icons.yaml
```

### تحديث Splash Screen
```bash
# إنشاء splash screen
flutter pub run flutter_native_splash:create

# حذف splash screen
flutter pub run flutter_native_splash:remove
```

---

## 🚀 Quick Build Script (Windows)

### استخدام build_release.bat
```cmd
# تشغيل script البناء الكامل
build_release.bat
```

يقوم بـ:
1. ✅ flutter clean
2. ✅ flutter pub get  
3. ✅ توليد الأيقونات والـ splash
4. ✅ Build App Bundle
5. ✅ Build Split APKs

---

## 📦 الملفات الناتجة

### بعد Build APK
```
build\app\outputs\flutter-apk\
├── app-armeabi-v7a-release.apk    (للأجهزة 32-bit القديمة)
├── app-arm64-v8a-release.apk      (للأجهزة 64-bit الحديثة)
└── app-x86_64-release.apk         (للـ emulators)
```

### بعد Build App Bundle
```
build\app\outputs\bundle\release\
└── app-release.aab                 (للرفع على Google Play)
```

---

## ⚙️ نصائح للأداء الأفضل

### Build أسرع
```bash
# تفعيل multidex
# في android/app/build.gradle.kts
android {
    defaultConfig {
        multiDexEnabled = true
    }
}

# تفعيل caching في Gradle
# في gradle.properties
org.gradle.caching=true
org.gradle.parallel=true
```

### تقليل حجم التطبيق
```bash
# Build مع code shrinking
flutter build apk --release --shrink

# Build مع obfuscation
flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info
```

---

## 🔄 Git Commands (للمشروع)

```bash
# حالة المشروع
git status

# إضافة التغييرات
git add .

# Commit
git commit -m "وصف التغيير"

# Push
git push origin main

# إنشاء branch جديد
git checkout -b feature/new-feature

# التبديل بين branches
git checkout main
```

---

## 📞 الدعم السريع

إذا واجهت مشكلة:

1. جرب `flutter clean && flutter pub get`
2. راجع `flutter doctor`
3. اقرأ error messages بعناية
4. راجع التوثيق في المشروع
5. تواصل: kerolesmored@gmail.com

---

## ✅ Checklist سريع

```bash
# قبل الـ commit
□ flutter analyze
□ flutter test
□ dart format lib/

# قبل الـ release
□ flutter clean
□ flutter pub get
□ flutter build appbundle --release
□ اختبار على جهاز حقيقي
```

---

**بالتوفيق! 🚀**


---

## 🛡️ حل مشكلة SSL Certificate Error

### ⚠️ إذا ظهرت هذه المشكلة عند البناء:
```
Got SSL handshake exception during request
PKIX path building failed
unable to find valid certification path to requested target
```

### ✅ الحل 1 (الأسرع والموصى به):
**غيّر شبكة الإنترنت:**
- استخدم VPN
- استخدم Mobile Hotspot
- جرب شبكة Wi-Fi مختلفة
- جرب من مكان آخر

### ✅ الحل 2: استخدم PowerShell Script:
```powershell
# في PowerShell (كمسؤول):
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
.\build_release_fix_ssl.ps1
```

### ✅ الحل 3: استخدم Batch Script:
```cmd
cd android
fix_ssl_and_build.bat
```

### ✅ الحل 4: تنظيف يدوي:
```bash
# 1. نظف كل شيء
flutter clean

# 2. احذف Gradle cache
cd android
Remove-Item -Recurse -Force .gradle
Remove-Item -Recurse -Force $env:USERPROFILE\.gradle\caches

# 3. أوقف Gradle daemons
.\gradlew --stop

# 4. حاول البناء
cd ..
flutter build appbundle --release
```

### ✅ الحل 5: تحقق من Firewall/Antivirus:
```bash
# تأكد أن التطبيقات التالية لها صلاحية الاتصال بالإنترنت:
# - Java
# - Gradle
# - Flutter
# - Android Studio
```

### 📝 ملاحظات مهمة:
- المشكلة غالباً بسبب Firewall/Proxy في الشبكة
- الحل الأسرع هو تغيير شبكة الإنترنت
- المشكلة ليست في التطبيق أو الكود
- بعد حل المشكلة، البناء سيعمل بشكل طبيعي

---
