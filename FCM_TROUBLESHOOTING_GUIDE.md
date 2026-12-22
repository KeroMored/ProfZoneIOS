# 🔍 دليل استكشاف أخطاء الإشعارات (FCM Troubleshooting)

## ⚠️ المشكلة: الإشعارات مش واصلة

### 🧪 خطوات الفحص السريع:

---

## 1️⃣ **فحص Firebase Console - Firestore**

### افتح Firestore وشوف:

#### أ) Collection: `notifications`
```
Firebase Console → Firestore → notifications
```
**تحقق من:**
- ✅ الإشعار اتسجل؟
- ✅ الحقول موجودة: `title`, `body`, `targetType`, `senderId`, `sentAt`
- ✅ فيه حقل `sent: true`؟
- ✅ فيه حقل `sentToTopic`؟
- ✅ فيه `fcmMessageId`؟

**إذا مفيش `sent: true`:**
→ Cloud Function مشتغلتش!

---

#### ب) Collection: `fcm_tokens`
```
Firebase Console → Firestore → fcm_tokens → {studentId}
```
**تحقق من:**
- ✅ الـ token موجود؟
- ✅ الـ `role: 'student'`؟
- ✅ الـ `updatedAt` حديث؟

**إذا مفيش token:**
→ الطالب مسجلش دخول بالتطبيق الجديد!

---

## 2️⃣ **فحص Cloud Functions Status**

### افتح Functions Dashboard:
```
Firebase Console → Functions
```

**تحقق من:**
- ✅ `sendNotificationToTopic` موجودة وشغالة؟
- ✅ Status: Active (أخضر)؟
- ✅ Invocations > 0؟
- ✅ Errors = 0؟

**إذا مفيش invocations:**
→ Function مش بتتنفذ!

**إذا فيه errors:**
→ شوف Error logs

---

## 3️⃣ **شوف Function Logs**

### طريقة 1: من Firebase Console
```
Firebase Console → Functions → sendNotificationToTopic → Logs
```

### طريقة 2: من VS Code Terminal
```bash
firebase functions:log --only sendNotificationToTopic
```

**دور على:**
- ❌ `Error sending message`
- ❌ `Registration token not valid`
- ❌ `Topic not found`
- ✅ `Successfully sent message`

---

## 4️⃣ **فحص Topic Subscription**

### المفروض الطالب مشترك في Topics:

**من App Code (عند Login):**
```dart
// في qr_login_cubit.dart - Line 108
await _fcmService.autoSubscribeToTopics(user);
```

**Topics المتوقعة:**
- `all_users` (للجميع)
- `all_students` (لكل الطلاب)
- `teacher_{teacherId}` (لكل مدرس الطالب تحته)

**كيف تتأكد؟**
```bash
# لا توجد طريقة مباشرة للتحقق من Firebase Console
# لكن يمكنك إضافة logs في التطبيق
```

---

## 5️⃣ **الحلول الممكنة:**

### **الحل 1: تأكد إن Cloud Function شغالة**

```bash
# 1. افتح Firebase Console
# 2. روح Functions
# 3. تأكد إن sendNotificationToTopic موجودة
# 4. لو مش موجودة، اعمل deploy تاني:

cd functions
firebase deploy --only functions:sendNotificationToTopic
```

---

### **الحل 2: تأكد إن الطالب سجل دخول بالتطبيق الجديد**

**الخطوات:**
1. الطالب يعمل **Logout**
2. يسجل دخول تاني بالـ QR
3. يتأكد إن Notification Permission مسموحة
4. المدرس يبعت إشعار تاني

**لماذا؟**
- التطبيق القديم مش فيه كود الاشتراك في Topics
- لازم يسجل دخول بالنسخة الجديدة

---

### **الحل 3: فحص الـ Notification Document**

افتح Firestore واعمل الآتي:

```
1. روح notifications collection
2. افتح آخر notification تم إنشاؤها
3. شوف الحقول:

الحقول المتوقعة:
{
  "senderId": "teacherId",
  "senderName": "اسم المدرس",
  "senderRole": "teacher",
  "title": "عنوان الإشعار",
  "body": "نص الإشعار",
  "targetType": "my_students" أو "all_students" أو "all_users",
  "sentAt": Timestamp,
  
  // بعد تنفيذ Cloud Function:
  "sent": true,
  "sentToTopic": "teacher_xyz" أو "all_students",
  "fcmMessageId": "projects/.../messages/...",
  "processedAt": Timestamp,
  "deliveryStatus": "sent"
}
```

**إذا مفيش `sent: true`:**
```
المشكلة: Cloud Function مشتغلتش
الحل:
1. تأكد إن Function deployed
2. شوف Function logs
3. تأكد إن Firestore Trigger شغال
```

---

### **الحل 4: اختبار يدوي**

**أرسل إشعار test من Firebase Console:**

```
1. Firebase Console → Cloud Messaging
2. اضغط "Send your first message"
3. Title: "Test"
4. Body: "Testing FCM"
5. في Target: اختار "Topic"
6. اكتب: all_students
7. اضغط Send
```

**إذا وصل:**
→ FCM شغال، المشكلة في Cloud Function

**إذا مووصلش:**
→ المشكلة في FCM Configuration أو Token

---

### **الحل 5: فحص Android Manifest**

تأكد من Permissions:

```xml
<!-- android/app/src/main/AndroidManifest.xml -->

<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

---

### **الحل 6: إعادة Deploy Functions**

```bash
cd w:\projects\mallawistudy
cd functions
npm install
firebase deploy --only functions
```

انتظر حتى يظهر:
```
✔ functions: Finished running predeploy script.
✔ functions[sendNotificationToTopic]: Successful create operation.
```

---

## 🎯 **الاختبار النهائي:**

### **الخطوات:**

1. **الطالب:**
   - Logout من التطبيق
   - Login مرة تانية بالـ QR
   - تأكد إن Notifications مسموحة

2. **المدرس:**
   - يبعت إشعار لـ "طلابي"
   - أو يبعت لـ "جميع الطلاب"

3. **الفحص:**
   - افتح Firestore → notifications
   - شوف آخر notification
   - تأكد إن `sent: true`
   - شوف `sentToTopic`

4. **الطالب:**
   - المفروض يوصله الإشعار فوراً
   - حتى لو التطبيق مقفول

---

## 📊 **جدول استكشاف الأخطاء:**

| المشكلة | السبب المحتمل | الحل |
|---------|--------------|------|
| مفيش `sent: true` في notification | Cloud Function مشتغلتش | Re-deploy functions |
| `sent: true` لكن مفيش إشعار | FCM Token غلط | Logout/Login |
| مفيش token في `fcm_tokens` | الطالب مسجلش دخول بالنسخة الجديدة | Login بالنسخة الجديدة |
| Error: `Topic not found` | الطالب مش مشترك في Topic | Logout/Login |
| Error: `Invalid registration token` | Token expired | Logout/Login |
| Function invocations = 0 | Firestore Trigger مش شغال | Re-deploy functions |
| Errors في Function logs | مشكلة في الكود | شوف Error message |

---

## 🚨 **السبب الأكثر احتمالاً:**

### **الطالب مش مسجل دخول بالتطبيق الجديد (v1.0.4)**

**السبب:**
- التطبيق القديم (v1.0.3) مفيهوش كود اشتراك Topics
- الطالب محتاج يسجل دخول بالنسخة الجديدة

**الحل:**
1. Logout
2. Login بالـ QR
3. التطبيق هيشترك في Topics تلقائياً
4. بعت إشعار تاني

---

## ✅ **Checklist سريع:**

```
☐ Cloud Function deployed?
☐ Firestore notification has sent: true?
☐ Student logged in with new app version?
☐ FCM token exists in fcm_tokens collection?
☐ Notification permissions granted on device?
☐ Function logs show success?
☐ Teacher-student link exists in teacher_student_links?
```

---

## 📞 **للدعم:**

إذا جربت كل الحلول ولسه مفيش إشعارات:

1. شوف Function logs في Firebase Console
2. ابعت screenshot من:
   - Firestore → notifications (آخر notification)
   - Firestore → fcm_tokens (token الطالب)
   - Functions → sendNotificationToTopic → Logs
