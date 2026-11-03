# 🔔 نظام الإشعارات عبر FCM Topics - مكتمل

## 📋 المشكلة الأصلية

عندما المدرس يبعت إشعار لـ "طلابي فقط" → **الإشعار مش بيوصل للطلاب!**

### السبب:
- الطالب كان بيسجل دخول ✅
- FCM token بيتحفظ ✅  
- **لكن مفيش اشتراك في topic المدرس** ❌

---

## ✅ الحل المُنفذ

### 1️⃣ تحديث FCM Service
**الملف:** `lib/core/services/fcm_service.dart`

#### دوال جديدة:

```dart
// اشتراك الطالب في topics كل مدرسينه
Future<void> subscribeStudentToTeachersTopics(String studentId)

// اشتراك طالب في topic مدرس واحد
Future<void> subscribeStudentToTeacherTopic({
  required String studentId,
  required String teacherId,
})

// إلغاء اشتراك الطالب من كل topics
Future<void> unsubscribeStudentFromAllTopics(String studentId)
```

#### آلية العمل:
1. **عند تسجيل دخول الطالب:**
   - يجلب كل المدرسين من `teacher_student_links`
   - يشترك في `all_students` topic
   - يشترك في `teacher_{teacherId}` لكل مدرس

2. **عند تسجيل الخروج:**
   - يلغي الاشتراك من كل topics

---

### 2️⃣ تحديث Auth Cubit
**الملف:** `lib/features/auth/presentation/cubit/auth_cubit.dart`

#### التعديل:
```dart
Future<void> _saveFCMToken(String userId, String role) async {
  // حفظ FCM token
  await FCMService().saveTokenToFirestore(userId: userId, role: role);
  
  // إذا المستخدم طالب → اشترك في topics المدرسين
  if (role == 'student') {
    await FCMService().subscribeStudentToTeachersTopics(userId);
  }
}
```

#### في signOut:
```dart
// إذا المستخدم طالب → إلغي الاشتراك من كل topics
if (currentState.user.role.name == 'student') {
  await FCMService().unsubscribeStudentFromAllTopics(currentState.user.id);
}
```

---

### 3️⃣ تحديث Cloud Functions
**الملف:** `functions/index.js`

#### دالة جديدة: `sendTeacherNotification`

```javascript
exports.sendTeacherNotification = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    // عند إنشاء notification جديد
    
    // إذا targetType = 'my_students'
    topic = `teacher_${teacherId}`;
    
    // إذا targetType = 'all_users'
    topic = 'all_students';
    
    // إرسال FCM للـ topic
    await admin.messaging().send({ topic: topic, ... });
  });
```

#### دالة مساعدة: `onStudentLinkedToTeacher`
- تحفظ log عند ربط طالب بمدرس جديد
- للتتبع والـ debugging

---

## 🔄 Flow الكامل

### السيناريو 1: طالب قديم يسجل دخول

```
1. الطالب يسجل دخول (QR / Student Code)
2. AuthCubit.signIn → _saveFCMToken
3. FCM token يتحفظ في fcm_tokens collection
4. subscribeStudentToTeachersTopics(studentId)
   ├─ Query: teacher_student_links where studentId = studentId
   ├─ subscribeToTopic('all_students')
   └─ for each teacher:
      └─ subscribeToTopic('teacher_{teacherId}')
```

### السيناريو 2: مدرس يبعت إشعار

```
1. المدرس يفتح: إرسال إشعار
2. يختار: "طلابي فقط" أو "الكل"
3. يكتب الرسالة ويضغط إرسال
4. التطبيق يحفظ notification في Firestore
5. Cloud Function: sendTeacherNotification تتفعل
   ├─ if targetType = 'my_students':
   │  └─ topic = 'teacher_{teacherId}'
   └─ else:
      └─ topic = 'all_students'
6. FCM يرسل للـ topic
7. كل الطلاب المشتركين في الـ topic يستلموا الإشعار
```

### السيناريو 3: طالب يسجل خروج

```
1. الطالب يضغط تسجيل خروج
2. AuthCubit.signOut
3. unsubscribeStudentFromAllTopics(studentId)
   ├─ Query: teacher_student_links where studentId = studentId
   ├─ unsubscribeFromTopic('all_students')
   └─ for each teacher:
      └─ unsubscribeFromTopic('teacher_{teacherId}')
4. deleteTokenFromFirestore(userId)
5. AuthRepository.signOut()
```

---

## 🎯 الـ Topics المستخدمة

| Topic Name | المشتركين | الاستخدام |
|-----------|----------|---------|
| `all_students` | كل الطلاب | إشعارات عامة من أي مدرس |
| `teacher_{teacherId}` | طلاب المدرس المحدد | إشعارات من مدرس لطلابه فقط |

### مثال:
- المدرس ID: `abc123`
- الطلاب بتوعه: `student1`, `student2`, `student3`

**Topics:**
- `teacher_abc123` ← مشترك فيه: student1, student2, student3
- `all_students` ← مشترك فيه: كل الطلاب في التطبيق

**لما المدرس يبعت:**
- "طلابي فقط" → يروح لـ `teacher_abc123` → يوصل لـ 3 طلاب
- "الكل" → يروح لـ `all_students` → يوصل لكل الطلاب

---

## 📱 الـ Notification Channels المطلوبة

يجب إنشاء channels في Flutter app:

```dart
// في FCM Service
const androidChannel = AndroidNotificationChannel(
  'teacher_announcements',
  'إشعارات المدرسين',
  description: 'إشعارات من المدرسين لطلابهم',
  importance: Importance.high,
);
```

---

## 🚀 خطوات النشر

### 1. Deploy Cloud Functions
```bash
cd functions
npm install
firebase deploy --only functions
```

### 2. اختبار النظام

#### أ. تسجيل دخول طالب:
1. افتح Flutter App (Debug mode)
2. سجل دخول كطالب (QR أو Student Code)
3. شوف Logs:
   ```
   🔍 Finding teachers for student: xyz123
   👥 Found 2 unique teachers
   ✅ Subscribed to all_students topic
   ✅ Subscribed to teacher_abc123
   ✅ Subscribed to teacher_def456
   🎉 Successfully subscribed to all teacher topics!
   ```

#### ب. إرسال إشعار:
1. سجل دخول كمدرس
2. اذهب لـ: الإشعارات → إرسال إشعار
3. اختر: "طلابي فقط"
4. اكتب رسالة واضغط إرسال
5. شوف Cloud Functions logs:
   ```
   🔔 New teacher notification created: notif_123
   📢 Sending to MY STUDENTS (teacher_abc123)
   ✅ FCM notification sent to topic: teacher_abc123
   📊 Estimated recipients: 15
   ```

#### ج. استلام الإشعار (على تطبيق الطالب):
- يجب أن يظهر notification في status bar
- عند الضغط عليه → يفتح صفحة الإشعارات

---

## 🐛 Debugging

### 1. الإشعار مش واصل؟

**شيك:**
- هل الطالب مسجل دخول؟
- هل FCM token موجود في `fcm_tokens` collection؟
- هل الطالب مشترك في topic المدرس؟
  ```dart
  // Add debug log في subscribeStudentToTeachersTopics
  debugPrint('✅ Subscribed to $topic');
  ```

### 2. Cloud Function فشلت؟

**شوف logs:**
```bash
firebase functions:log --only sendTeacherNotification
```

**أخطاء شائعة:**
- `topic not found` → الطالب مش مشترك
- `invalid topic name` → اسم الـ topic غلط
- `authentication error` → Firebase Admin SDK مش initialized

### 3. الطالب مش بيشترك؟

**شيك:**
- هل `teacher_student_links` فيه records للطالب؟
  ```
  Query: teacher_student_links
  where studentId = 'xyz123'
  where isActive = true
  ```
- هل الـ role صح في auth (`student` مش `teacher`)?

---

## 📊 Collections المستخدمة

### 1. `fcm_tokens`
```json
{
  "userId": "student_123",
  "token": "fcm_token_here",
  "role": "student",
  "platform": "android",
  "updatedAt": "2026-10-17T..."
}
```

### 2. `teacher_student_links`
```json
{
  "teacherId": "teacher_abc",
  "studentId": "student_123",
  "isActive": true,
  "groupId": "group_xyz",
  "createdAt": "2026-01-01T..."
}
```

### 3. `notifications`
```json
{
  "senderId": "teacher_abc",
  "senderName": "أستاذ أحمد",
  "senderRole": "teacher",
  "title": "أستاذ أحمد",
  "body": "يرجى حل الواجب",
  "targetType": "my_students",
  "sentAt": "2026-10-17T...",
  "fcmSent": true,
  "fcmTopic": "teacher_abc",
  "recipientCount": 15
}
```

### 4. `fcm_subscription_logs` (اختياري)
```json
{
  "studentId": "student_123",
  "teacherId": "teacher_abc",
  "topic": "teacher_abc",
  "action": "should_subscribe",
  "createdAt": "2026-10-17T..."
}
```

---

## ⚡ Performance Notes

### حجم الاستعلامات:
- **Login:** 1 query لـ `teacher_student_links` (cached بعد أول مرة)
- **Send Notification:** 1 document write + 1 topic send
- **Logout:** 1 query لـ `teacher_student_links` (للـ unsubscribe)

### تحسينات مستقبلية:
1. Cache teacher IDs في local storage
2. Batch subscription (إذا كان عدد المدرسين كبير)
3. Retry logic للاشتراكات الفاشلة

---

## ✅ Testing Checklist

- [ ] طالب يسجل دخول → يشترك في topics
- [ ] مدرس يبعت "طلابي فقط" → يوصل للطلاب بس
- [ ] مدرس يبعت "الكل" → يوصل لكل الطلاب
- [ ] طالب يسجل خروج → يلغي الاشتراك
- [ ] Cloud Function logs صحيحة
- [ ] Notification تظهر في الطالب app
- [ ] Notification data صحيحة (teacherName, body, etc.)

---

## 📞 للدعم

إذا واجهت أي مشكلة:
1. شيك Cloud Functions logs: `firebase functions:log`
2. شيك Flutter console للـ FCM logs
3. تأكد من الـ Firestore rules تسمح بقراءة `teacher_student_links`
4. تأكد من Firebase Cloud Messaging API مُفعل

---

**🎉 النظام جاهز للاستخدام!**

Date: October 17, 2026
