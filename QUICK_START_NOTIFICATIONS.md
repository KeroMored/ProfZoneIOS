# 🚀 البدء السريع - نظام الإشعارات

## ⚡ **3 خطوات فقط للتفعيل**

### **الخطوة 1: تثبيت Cloud Function**
```bash
cd functions
npm install
firebase deploy --only functions
```

### **الخطوة 2: تحديث Firestore Rules**
1. افتح [Firebase Console](https://console.firebase.google.com)
2. اختر مشروعك
3. اذهب إلى **Firestore Database** → **Rules**
4. افتح ملف `FIRESTORE_RULES_NOTIFICATIONS.txt`
5. انسخ المحتوى وأضفه إلى القواعد
6. اضغط **Publish**

### **الخطوة 3: اختبر!**
```bash
# قم بتثبيت APK الموجود في:
build\app\outputs\flutter-apk\app-debug.apk

# أو قم ببناء وتشغيل مباشرة:
flutter run
```

---

## 📱 **كيفية الاستخدام**

### **👨‍🏫 للمدرس:**
1. افتح التطبيق → سجل دخول
2. اذهب إلى تبويب **"المزيد"**
3. اضغط على **"الإشعارات"**
4. اضغط على زر **(+)** الأصفر
5. اختر: **طلابي فقط** أو **جميع المستخدمين**
6. اكتب محتوى الإشعار
7. اضغط **"إرسال الإشعار"**

### **👨‍🎓 للطالب:**
1. افتح التطبيق → سجل دخول
2. اذهب إلى تبويب **"سجل الحضور"**
3. ستجد أيقونة جرس 🔔 في الأعلى
4. إذا وصلك إشعار، سترى رقم (Badge) عليها
5. اضغط على الجرس لقراءة الإشعارات

---

## ✅ **تأكد من النجاح**

### **في Firebase Console:**

1. **FCM Tokens:**
   - Firestore → `fcm_tokens`
   - يجب أن ترى token لكل مستخدم

2. **Notifications:**
   - Firestore → `notifications`
   - يجب أن ترى الإشعارات المُرسلة

3. **User Notifications:**
   - Firestore → `user_notifications/{userId}/notifications`
   - يجب أن ترى الإشعارات المُستلمة

4. **Cloud Function Logs:**
   - Firebase Console → **Functions** → **Logs**
   - تحقق من عدم وجود أخطاء

---

## 🐛 **حل المشاكل السريع**

### **المشكلة: الإشعارات لا تصل**

✅ **الحلول:**
1. تأكد من أن Cloud Function تم رفعها:
   ```bash
   firebase functions:list
   ```

2. تحقق من الـ logs:
   ```bash
   firebase functions:log
   ```

3. تأكد من وجود FCM tokens في Firestore

4. تأكد من تحديث AndroidManifest.xml

### **المشكلة: Badge لا يظهر**

✅ **الحلول:**
1. تأكد من وجود إشعارات في `user_notifications/{userId}/notifications`
2. تأكد من `isRead: false`
3. أعد تشغيل التطبيق

### **المشكلة: Cloud Function تفشل**

✅ **الحلول:**
1. تحقق من Logs في Firebase Console
2. تأكد من تثبيت dependencies:
   ```bash
   cd functions
   npm install
   ```

---

## 📞 **للدعم**

راجع الملفات التالية للمزيد من التفاصيل:
- `NOTIFICATIONS_DEPLOYMENT_GUIDE.md` - دليل شامل
- `NOTIFICATIONS_SYSTEM_COMPLETE.md` - وثائق فنية
- `WORK_COMPLETE_SUMMARY.md` - ملخص العمل

---

**🎉 استمتع بنظام الإشعارات! 🎉**
