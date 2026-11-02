# ⚡ أوامر Firebase السريعة

## 🔐 **تسجيل الدخول/الخروج:**

```cmd
# تسجيل الدخول
firebase login

# إعادة تسجيل الدخول
firebase login --reauth

# تسجيل الخروج
firebase logout

# عرض المستخدم الحالي
firebase login:list
```

---

## 🚀 **رفع (Deploy):**

```cmd
# رفع كل شيء
firebase deploy

# رفع Functions فقط
firebase deploy --only functions

# رفع Firestore Rules فقط
firebase deploy --only firestore:rules

# رفع Storage Rules فقط
firebase deploy --only storage

# رفع Hosting فقط
firebase deploy --only hosting
```

---

## 📋 **Functions:**

```cmd
# عرض قائمة Functions
firebase functions:list

# عرض Logs
firebase functions:log

# عرض Logs لـ Function محددة
firebase functions:log --only sendNotificationToUsers

# عرض Logs آخر ساعة
firebase functions:log --since 1h

# حذف Function
firebase functions:delete sendNotificationToUsers

# تشغيل Functions محلياً (Emulator)
firebase emulators:start --only functions
```

---

## 🗄️ **Firestore:**

```cmd
# رفع Firestore Rules
firebase deploy --only firestore:rules

# رفع Firestore Indexes
firebase deploy --only firestore:indexes

# تشغيل Firestore Emulator
firebase emulators:start --only firestore

# حذف بيانات من Firestore
firebase firestore:delete [path] --recursive
```

---

## 💾 **Storage:**

```cmd
# رفع Storage Rules
firebase deploy --only storage

# عرض Storage Usage
firebase storage:usage
```

---

## 📊 **المشروع:**

```cmd
# عرض معلومات المشروع
firebase projects:list

# تحديد المشروع الافتراضي
firebase use [project-id]

# عرض المشروع الحالي
firebase use

# إضافة alias للمشروع
firebase use --add

# عرض عنوان Console
firebase open
```

---

## 🧪 **Emulators:**

```cmd
# تشغيل كل الـ Emulators
firebase emulators:start

# تشغيل Functions فقط
firebase emulators:start --only functions

# تشغيل Firestore فقط
firebase emulators:start --only firestore

# تشغيل مع استيراد بيانات
firebase emulators:start --import=./emulator-data

# إيقاف Emulators
Ctrl + C
```

---

## 📈 **Hosting:**

```cmd
# رفع Hosting
firebase deploy --only hosting

# عرض Hosting URLs
firebase hosting:sites:list

# حذف نسخة Hosting قديمة
firebase hosting:clone [source] [target]
```

---

## 🔧 **تهيئة (Init):**

```cmd
# تهيئة مشروع جديد
firebase init

# تهيئة Functions
firebase init functions

# تهيئة Firestore
firebase init firestore

# تهيئة Hosting
firebase init hosting
```

---

## 📦 **NPM/Dependencies:**

```cmd
# تثبيت Firebase Tools
npm install -g firebase-tools

# تحديث Firebase Tools
npm update -g firebase-tools

# إلغاء تثبيت Firebase Tools
npm uninstall -g firebase-tools

# عرض إصدار Firebase Tools
firebase --version

# تثبيت dependencies في Functions
cd functions
npm install
cd ..
```

---

## 🆘 **المساعدة:**

```cmd
# عرض مساعدة عامة
firebase --help

# مساعدة لأمر معين
firebase deploy --help

# عرض الوثائق
firebase open docs
```

---

## 🎯 **الأوامر الأكثر استخداماً في مشروعك:**

### **1. رفع Cloud Function للإشعارات:**
```cmd
cd W:\projects\mallawistudy
firebase deploy --only functions
```

### **2. مراقبة Logs:**
```cmd
firebase functions:log --only sendNotificationToUsers
```

### **3. رفع Firestore Rules:**
```cmd
firebase deploy --only firestore:rules
```

### **4. عرض قائمة Functions:**
```cmd
firebase functions:list
```

### **5. تسجيل دخول جديد:**
```cmd
firebase login --reauth
```

---

## 🔍 **أوامر التشخيص:**

```cmd
# فحص المشروع
firebase projects:list

# فحص Functions
firebase functions:list

# عرض استهلاك الموارد
firebase apps:list

# عرض معلومات الإعداد
firebase setup:web
```

---

## 🚨 **أوامر الطوارئ:**

```cmd
# إعادة تسجيل الدخول
firebase login --reauth

# إعادة رفع Functions
firebase deploy --only functions --force

# حذف Cache
firebase logout
firebase login

# عرض أخطاء مفصلة
firebase deploy --only functions --debug
```

---

## 📝 **ملاحظات مهمة:**

### ⚠️ **CMD vs PowerShell:**
- استخدم **Command Prompt (CMD)** دائماً
- تجنب **PowerShell** لأنه يحتاج علامات تنصيص خاصة

### ⚠️ **المسار (Path):**
- تأكد أنك في مجلد المشروع قبل تنفيذ الأوامر:
```cmd
cd W:\projects\mallawistudy
```

### ⚠️ **Billing:**
- Cloud Functions تحتاج **Blaze Plan**
- الاستخدام العادي مجاني بالكامل

---

## 🎓 **أمثلة عملية:**

### **مثال 1: رفع Functions ومراقبة Logs:**
```cmd
cd W:\projects\mallawistudy
firebase deploy --only functions
firebase functions:log
```

### **مثال 2: تحديث Rules واختبارها:**
```cmd
firebase deploy --only firestore:rules
firebase firestore:rules:get
```

### **مثال 3: حل مشكلة Permission:**
```cmd
firebase logout
firebase login
firebase deploy --only functions
```

---

## 📚 **روابط مفيدة:**

- **Firebase Console:** https://console.firebase.google.com
- **Firebase Documentation:** https://firebase.google.com/docs
- **Cloud Functions Docs:** https://firebase.google.com/docs/functions
- **Firebase CLI Reference:** https://firebase.google.com/docs/cli

---

**🚀 احفظ هذا الملف للرجوع إليه دائماً!**
