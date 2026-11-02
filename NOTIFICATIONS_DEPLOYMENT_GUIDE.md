# 🔔 دليل تفعيل نظام الإشعارات

## ✅ **ما تم إنجازه**

### 1. **الملفات المُنشأة:**
- ✅ `lib/core/services/fcm_service.dart` - خدمة FCM
- ✅ `lib/features/notifications/data/models/notification_model.dart` - نموذج البيانات
- ✅ `lib/features/notifications/presentation/screens/send_notification_screen.dart` - شاشة إرسال الإشعار
- ✅ `lib/features/notifications/presentation/screens/teacher_notifications_screen.dart` - شاشة إشعارات المدرس
- ✅ `lib/features/notifications/presentation/screens/student_notifications_screen.dart` - شاشة إشعارات الطالب
- ✅ `functions/index.js` - Firebase Cloud Function
- ✅ `functions/package.json` - dependencies للCloud Function

### 2. **التعديلات المُنفذة:**
- ✅ `lib/main.dart` - تمت إضافة FCM initialization
- ✅ `lib/features/auth/presentation/cubit/auth_cubit.dart` - حفظ FCM token عند تسجيل الدخول
- ✅ `lib/features/home/presentation/screens/student_dashboard_screen.dart` - إضافة زر الجرس مع Badge
- ✅ `lib/features/home/presentation/screens/teacher_dashboard_screen.dart` - إضافة زر الإشعارات
- ✅ `android/app/src/main/AndroidManifest.xml` - إضافة permissions وmetadata للFCM

---

## 📋 **خطوات التفعيل المتبقية**

### 1. **تثبيت Dependencies للCloud Function**

```bash
cd functions
npm install
```

### 2. **تسجيل الدخول إلى Firebase**

```bash
firebase login
```

### 3. **تهيئة Firebase Functions (إذا لم يتم بالفعل)**

```bash
firebase init functions
```

اختر:
- Use existing project
- JavaScript
- Don't overwrite existing files

### 4. **رفع Cloud Function**

```bash
firebase deploy --only functions
```

### 5. **تحديث Firestore Security Rules**

افتح Firebase Console → Firestore Database → Rules
انسخ القواعد من ملف `FIRESTORE_RULES_NOTIFICATIONS.txt` وأضفها إلى القواعد الموجودة.

### 6. **بناء التطبيق**

```bash
flutter clean
flutter pub get
flutter build apk --debug
```

---

## 🧪 **اختبار النظام**

### **للمدرس:**
1. سجل دخول كمدرس
2. اذهب إلى "المزيد" → اضغط على "الإشعارات"
3. اضغط على زر (+) لإرسال إشعار جديد
4. اختر "طلابي فقط" أو "جميع المستخدمين"
5. اكتب محتوى الإشعار
6. اضغط "إرسال الإشعار"

### **للطالب:**
1. سجل دخول كطالب
2. اذهب إلى تبويب "سجل الحضور"
3. شاهد أيقونة الجرس 🔔 في الأعلى
4. إذا وصلك إشعار جديد، سترى Badge بالعدد
5. اضغط على الجرس لرؤية كل الإشعارات
6. اضغط على إشعار لتوسيعه وقراءته بالكامل

---

## 🔍 **التحقق من عمل النظام**

### **تحقق من Firebase Console:**

1. **FCM Tokens:**
   - Firestore → `fcm_tokens` collection
   - يجب أن ترى token لكل مستخدم مسجل دخول

2. **Notifications:**
   - Firestore → `notifications` collection
   - يجب أن ترى الإشعارات المُرسلة من المدرسين

3. **User Notifications:**
   - Firestore → `user_notifications/{userId}/notifications`
   - يجب أن ترى الإشعارات المُستلمة لكل طالب

4. **Cloud Function Logs:**
   - Firebase Console → Functions → Logs
   - تحقق من عدم وجود أخطاء

---

## ⚡ **الميزات الرئيسية**

### ✅ **للمدرس:**
- إرسال إشعارات لطلابه فقط أو لكل المستخدمين
- عرض تاريخ الإشعارات المُرسلة
- معرفة عدد المستلمين لكل إشعار

### ✅ **للطالب:**
- استقبال الإشعارات من المدرسين
- Badge على أيقونة الجرس بعدد الإشعارات غير المقروءة
- الإشعارات قابلة للتوسيع (expandable) لقراءة الرسائل الطويلة
- تحديد الإشعارات كمقروءة
- تحديد الكل كمقروء بضغطة واحدة

### ✅ **الأداء:**
- لا توجد قراءات Firestore زائدة
- FCM tokens تُحفظ مرة واحدة فقط عند تسجيل الدخول
- Cloud Function تتعامل مع الإرسال بكفاءة (batching)
- الإشعارات تُحفظ في cache محلي

---

## 🐛 **استكشاف الأخطاء**

### **المشكلة: الإشعارات لا تصل**

1. تحقق من أن Cloud Function تم رفعها بنجاح:
   ```bash
   firebase functions:list
   ```

2. تحقق من logs:
   ```bash
   firebase functions:log
   ```

3. تأكد من وجود FCM tokens في Firestore:
   - Firestore → `fcm_tokens` collection

4. تحقق من AndroidManifest.xml - يجب أن يحتوي على permissions

### **المشكلة: Badge لا يظهر**

1. تحقق من أن الإشعار تم إنشاؤه في `user_notifications/{userId}/notifications`
2. تحقق من أن `isRead: false` في الإشعار

### **المشكلة: Cloud Function تفشل**

1. تحقق من أن Firebase Admin SDK مُثبت:
   ```bash
   cd functions
   npm install firebase-admin
   ```

2. تحقق من Logs في Firebase Console
3. تأكد من أن Service Account لديه الصلاحيات المناسبة

---

## 📱 **التوافق**

- ✅ Android 5.0+ (API 21+)
- ✅ iOS 10.0+
- ✅ Expandable notifications (BigTextStyle)
- ✅ Foreground & Background handling
- ✅ Notification click handling
- ✅ Badge count on bell icon

---

## 🎉 **النظام جاهز للاستخدام!**

بعد تنفيذ الخطوات أعلاه، نظام الإشعارات سيعمل بالكامل.

إذا واجهت أي مشاكل، راجع:
1. Firebase Console Logs
2. Flutter Console Output
3. Firestore Security Rules

---

**آخر تحديث:** اليوم
**الحالة:** ✅ جاهز للتفعيل
