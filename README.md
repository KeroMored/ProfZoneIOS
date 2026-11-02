# 🎓 ProfZone - منصة تعليمية متكاملة

![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![License](https://img.shields.io/badge/license-MIT-green.svg)

منصة تعليمية شاملة للمدرسين والطلاب تتيح إدارة الحضور، الامتحانات، والتواصل بسهولة وكفاءة.

---

## ✨ المميزات

### 📊 للمدرسين:
- إدارة المجموعات والطلاب
- تسجيل الحضور والغياب باستخدام QR Code
- إنشاء وإدارة الامتحانات الإلكترونية
- متابعة أداء الطلاب وتقدمهم الدراسي
- إرسال الإشعارات والواجبات
- تتبع المدفوعات

### 👨‍🎓 للطلاب:
- عرض الجداول الدراسية
- تسجيل الحضور عبر QR Code
- حل الامتحانات الإلكترونية
- عرض النتائج والدرجات
- استقبال الإشعارات والواجبات
- عرض سجل الحضور والغياب

### 🔐 الأمان:
- تشفير كامل للبيانات
- نظام صلاحيات متقدم
- حماية معلومات الطلاب

### 💡 سهولة الاستخدام:
- واجهة عربية سهلة الاستخدام
- تصميم عصري وجذاب
- دعم كامل للغة العربية

### 📱 العمل دون اتصال:
- إمكانية تسجيل الحضور بدون إنترنت
- مزامنة تلقائية عند الاتصال

---

## 🛠️ التقنيات المستخدمة

- **Flutter** - تطوير تطبيقات متعددة المنصات
- **Firebase** - قاعدة البيانات والمصادقة
  - Firestore - قاعدة بيانات في الوقت الفعلي
  - Authentication - نظام المصادقة
  - Storage - تخزين الصور
  - Crashlytics - تتبع الأخطاء
- **Drift** - قاعدة بيانات محلية (SQLite)
- **BLoC/Cubit** - إدارة الحالة
- **Go Router** - التنقل والتوجيه
- **QR Code** - مسح وإنشاء أكواد QR

---

## 📦 البدء

### المتطلبات:
- Flutter SDK ^3.10.7
- Android Studio / VS Code
- Firebase Account
- Android SDK (API 21+)

### التثبيت:

1. **استنساخ المشروع:**
```bash
git clone https://github.com/yourusername/profzone.git
cd profzone
```

2. **تثبيت Dependencies:**
```bash
flutter pub get
```

3. **إعداد Firebase:**
   - أنشئ مشروع جديد في [Firebase Console](https://console.firebase.google.com/)
   - أضف Android app بـ package name: `com.mored.profzone`
   - نزّل `google-services.json` وضعه في `android/app/`

4. **تشغيل التطبيق:**
```bash
flutter run
```

---

## 🚀 النشر على Google Play

### الخطوات السريعة:

1. **إنشاء Keystore:**
```bash
cd android
create_keystore.bat
```

2. **إنشاء key.properties:**
أنشئ ملف `android/key.properties`:
```properties
storePassword=YOUR_PASSWORD
keyPassword=YOUR_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

3. **بناء AAB:**
```bash
flutter build appbundle --release
```

4. **رفع على Google Play Console**

**للمزيد من التفاصيل، راجع:** `START_HERE.md`

---

## 📁 هيكل المشروع

```
lib/
├── config/           # التكوينات (Theme, Routes, etc.)
├── core/             # الأساسيات (DI, Utils, etc.)
├── features/         # الميزات
│   ├── auth/         # المصادقة
│   ├── home/         # الصفحة الرئيسية
│   ├── groups/       # إدارة المجموعات
│   ├── students/     # إدارة الطلاب
│   ├── attendance/   # نظام الحضور
│   ├── exams/        # نظام الامتحانات
│   └── ...
└── shared/           # المكونات المشتركة
```

---

## 📖 الوثائق

- 📘 [دليل النشر الشامل](GOOGLE_PLAY_DEPLOYMENT_GUIDE.md)
- ⚡ [البداية السريعة](QUICK_START_DEPLOYMENT.md)
- ✅ [قائمة التحقق](DEPLOYMENT_CHECKLIST.md)
- 🎨 [دليل الأيقونات](ICON_GUIDE.md)
- 📊 [ملخص التجهيزات](DEPLOYMENT_SUMMARY.md)
- 🚀 [ابدأ من هنا](START_HERE.md)

---

## 🔧 السكريبتات المساعدة

- `android/create_keystore.bat` - إنشاء keystore للتوقيع
- `build_release.bat` - بناء APK/AAB بسهولة

---

## 🤝 المساهمة

نرحب بالمساهمات! إذا كنت ترغب في المساهمة:

1. Fork المشروع
2. أنشئ branch جديد (`git checkout -b feature/AmazingFeature`)
3. Commit التغييرات (`git commit -m 'Add some AmazingFeature'`)
4. Push للـ branch (`git push origin feature/AmazingFeature`)
5. افتح Pull Request

---

## 📝 الترخيص

هذا المشروع مرخص تحت رخصة MIT - راجع ملف [LICENSE](LICENSE) للتفاصيل.

---

## 📧 التواصل

- **Email:** support@profzone.com
- **Website:** [profzone.com](https://profzone.com)
- **Facebook:** [@ProfZoneApp](https://facebook.com/profzoneapp)

---

## 🎉 شكر خاص

شكراً لجميع المساهمين والمطورين الذين ساعدوا في إنجاز هذا المشروع!

---

## 📱 معلومات التطبيق

**Package Name:** `com.mored.profzone`  
**App Name:** ProfZone  
**Version:** 1.0.0+1  
**Min SDK:** 21 (Android 5.0)  
**Category:** Education  

---

## 🔄 التحديثات

### v1.0.0 (الإصدار الأول)
- ✅ نظام إدارة الحضور
- ✅ نظام الامتحانات الإلكترونية
- ✅ متابعة أداء الطلاب
- ✅ نظام الإشعارات
- ✅ QR Code للحضور
- ✅ العمل بدون إنترنت

---

**Made with ❤️ in Egypt**

---

## ⭐ إذا أعجبك المشروع

إذا أعجبك هذا المشروع، لا تنسَ إعطاءه نجمة ⭐ على GitHub!

---

**© 2024 ProfZone. All rights reserved.**
