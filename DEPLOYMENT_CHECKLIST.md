# ✅ Deployment Checklist - ProfZone

## 📦 قبل البناء

- [ ] التأكد من package name: `com.mored.profzone`
- [ ] التأكد من app name: `ProfZone`
- [ ] التأكد من version في pubspec.yaml
- [ ] مراجعة جميع الأكواد وإزالة التعليقات الزائدة
- [ ] اختبار جميع الميزات على emulator/device
- [ ] التأكد من عمل Firebase بشكل صحيح

## 🔐 إعداد التوقيع

- [ ] إنشاء keystore باستخدام `android/create_keystore.bat`
- [ ] حفظ passwords الـ keystore في مكان آمن
- [ ] إنشاء ملف `android/key.properties` من template
- [ ] التأكد أن keystore وkey.properties في .gitignore
- [ ] **النسخ الاحتياطي للـ keystore خارج المشروع!**

## 🏗️ البناء

- [ ] تشغيل `flutter clean`
- [ ] تشغيل `flutter pub get`
- [ ] بناء APK للاختبار: `flutter build apk --release`
- [ ] اختبار APK على جهاز حقيقي
- [ ] بناء AAB للنشر: `flutter build appbundle --release`

## 🎨 المواد التسويقية

### App Icon
- [ ] تصميم App Icon بحجم 512x512 px
- [ ] حفظه كـ PNG
- [ ] رفعه في Google Play Console

### Feature Graphic
- [ ] تصميم Feature Graphic بحجم 1024x500 px
- [ ] إضافة اسم التطبيق ووصف مختصر
- [ ] رفعه في Google Play Console

### Screenshots
- [ ] أخذ screenshots من التطبيق (على الأقل 2، ويفضل 4-8)
- [ ] Screenshots للـ Phone (إجباري)
- [ ] Screenshots للـ Tablet (اختياري)
- [ ] إضافة نصوص توضيحية إذا لزم الأمر

## 📝 معلومات Store Listing

- [ ] كتابة Short description (80 حرف)
- [ ] كتابة Full description
- [ ] اختيار Category: Education
- [ ] إضافة Contact email
- [ ] إضافة Website (اختياري)

## 🔒 Privacy & Content

- [ ] إنشاء Privacy Policy ورفعها على موقع
- [ ] إضافة رابط Privacy Policy
- [ ] ملء استمارة Data Safety
- [ ] ملء استمارة Content Rating
- [ ] تحديد Target Audience
- [ ] تحديد إذا كان يحتوي على Ads أم لا

## 🚀 Firebase

- [ ] التأكد من package name في Firebase: `com.mored.profzone`
- [ ] التأكد من `google-services.json` محدث
- [ ] اختبار Authentication
- [ ] اختبار Firestore
- [ ] اختبار Storage
- [ ] مراجعة Firebase Rules

## 📤 الرفع على Google Play

- [ ] إنشاء حساب Google Play Developer ($25)
- [ ] إنشاء app جديد في Console
- [ ] رفع AAB file
- [ ] كتابة Release notes
- [ ] مراجعة جميع المعلومات
- [ ] إرسال للمراجعة

## ⚡ بعد النشر

- [ ] متابعة حالة المراجعة
- [ ] الرد على أي ملاحظات من Google
- [ ] إعداد Analytics لمتابعة الاستخدام
- [ ] متابعة التقييمات والتعليقات
- [ ] إعداد خطة للتحديثات المستقبلية

---

## 📞 معلومات مهمة

**Package Name:** `com.mored.profzone`  
**App Name:** `ProfZone`  
**Current Version:** 1.0.0+1  

**Keystore Location:** `android/upload-keystore.jks`  
**Key Properties:** `android/key.properties`  

**⚠️ CRITICAL: احفظ نسخة احتياطية من:**
- `upload-keystore.jks`
- Passwords
- `google-services.json`

**إذا فقدت الـ keystore، لن تستطيع تحديث التطبيق على Google Play أبداً!**

---

## 📚 مصادر مفيدة

- [Google Play Console](https://play.google.com/console)
- [Flutter Release Build Guide](https://docs.flutter.dev/deployment/android)
- [Firebase Console](https://console.firebase.google.com/)
- [Material Design Icons](https://fonts.google.com/icons)

---

**Last Updated:** [DATE]  
**Status:** [ ] Draft | [ ] Ready | [ ] Published
