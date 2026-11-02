# ⚡ دليل سريع - نشر ProfZone على Google Play

## الخطوات الأساسية (30 دقيقة):

### 1️⃣ إنشاء Keystore (5 دقائق)

```bash
cd android
.\create_keystore.bat
```

**املأ المعلومات:**
- Password: اختر password قوي واحفظه!
- Name: Mored
- Organization: ProfZone
- City: Cairo
- Country: EG

### 2️⃣ إنشاء key.properties (2 دقيقة)

في مجلد `android`، أنشئ ملف `key.properties`:

```properties
storePassword=YOUR_PASSWORD_HERE
keyPassword=YOUR_PASSWORD_HERE
keyAlias=upload
storeFile=upload-keystore.jks
```

### 3️⃣ بناء AAB (5 دقائق)

```bash
# في مجلد المشروع الرئيسي
.\build_release.bat
```

اختر رقم `1` لبناء AAB.

الملف سيكون في: `build\app\outputs\bundle\release\app-release.aab`

### 4️⃣ اختبار APK (اختياري - 5 دقائق)

```bash
flutter build apk --release
```

نصّب الـ APK على جهازك واختبر التطبيق.

### 5️⃣ إنشاء حساب Google Play (10 دقائق)

1. اذهب إلى: https://play.google.com/console
2. ادفع $25 (مرة واحدة)
3. املأ معلومات الحساب

### 6️⃣ رفع التطبيق (3 دقائق)

1. Create app → املأ المعلومات الأساسية
2. اذهب لـ Production → Create new release
3. ارفع ملف `app-release.aab`
4. اكتب Release notes
5. Save

---

## ✅ المطلوب قبل الإرسال للمراجعة:

### معلومات إجبارية:
- [x] App name: ProfZone
- [ ] App icon (512x512)
- [ ] Feature graphic (1024x500)
- [ ] Screenshots (على الأقل 2)
- [ ] Short description (80 حرف)
- [ ] Full description
- [ ] Privacy policy URL
- [ ] Category: Education
- [ ] Content rating
- [ ] Target audience

---

## 🎨 تجهيز المواد بسرعة:

### App Icon:
استخدم Canva أو أي أداة تصميم:
- حجم 512x512
- خلفية زرقاء `#153d6e`
- حرف "P" أو رمز تعليمي

### Feature Graphic:
- حجم 1024x500
- شعار + اسم التطبيق + نص مختصر

### Screenshots:
خذ 4 صور من التطبيق:
1. الشاشة الرئيسية
2. صفحة الحضور
3. صفحة الامتحانات
4. صفحة النتائج

---

## 📝 نماذج جاهزة:

### Short Description:
```
منصة تعليمية شاملة لإدارة الحضور والامتحانات والتواصل
```

### Release Notes (أول إصدار):
```
🎉 الإصدار الأول من ProfZone

المميزات:
✅ إدارة الحضور بـ QR Code
✅ الامتحانات الإلكترونية
✅ متابعة أداء الطلاب
✅ نظام إشعارات متكامل
✅ واجهة عربية سهلة
```

### Privacy Policy (مبسط):
```markdown
# سياسة الخصوصية

ProfZone يحترم خصوصيتك.

## المعلومات المجمّعة:
- الاسم والبريد الإلكتروني
- معلومات الحضور والامتحانات
- الصور (اختياري)

## الاستخدام:
- تقديم الخدمة
- تحسين التجربة
- التواصل مع المستخدمين

## الأمان:
نستخدم Firebase وتشفير SSL.

## التواصل:
support@profzone.com
```

---

## ⚡ أوامر سريعة:

```bash
# تنظيف المشروع
flutter clean

# تحديث الـ dependencies
flutter pub get

# بناء APK
flutter build apk --release

# بناء AAB
flutter build appbundle --release

# اختبار على جهاز
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## 🚨 أخطاء شائعة وحلولها:

### Error: keystore not found
**الحل:** تأكد من وجود `upload-keystore.jks` و `key.properties`

### Error: invalid key password
**الحل:** راجع الـ password في `key.properties`

### Error: version conflict
**الحل:** زود الـ version code في `pubspec.yaml`

### Firebase error
**الحل:** تأكد من `google-services.json` موجود ومحدّث

---

## 📞 دعم سريع:

**مشكلة في البناء؟**
```bash
flutter clean
flutter pub get
flutter build apk --release
```

**مشكلة في التوقيع؟**
- تحقق من `key.properties`
- تحقق من `upload-keystore.jks`

**مشكلة في Google Play?**
- تأكد من ملء جميع الحقول المطلوبة
- راجع Content rating
- راجع Data safety

---

## ✅ Checklist سريع:

قبل الإرسال:
- [ ] تم إنشاء keystore
- [ ] تم بناء AAB
- [ ] تم اختبار APK
- [ ] جاهزة App icon
- [ ] جاهزة Feature graphic
- [ ] جاهزة Screenshots
- [ ] تم كتابة الوصف
- [ ] جاهزة Privacy policy
- [ ] تم ملء Content rating

---

**الوقت المتوقع للمراجعة:** 3-7 أيام

**Good luck! 🚀**
