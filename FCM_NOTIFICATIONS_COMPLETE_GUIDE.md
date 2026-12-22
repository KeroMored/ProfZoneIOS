# 🔔 دليل إشعارات FCM - النظام الكامل

## 📋 **نظرة عامة**

### **FCM Topics المستخدمة:**
```
📢 all_users           → كل المستخدمين (طلاب + مدرسين)
📢 teacher_{teacherId} → طلاب المدرس ده بس
```

---

## 🎯 **كيف يعمل النظام؟**

### **1️⃣ الطالب يشترك في Topics:**

**A) عند فتح التطبيق:**
- `lib/main.dart` → `_autoSubscribeToFCMTopics()`
- الطالب يشترك في:
  - ✅ `all_users` topic
  - ✅ `teacher_{teacherId}` لكل مدرسينه

**B) عند ربط طالب بمدرس:**
- Cloud Function: `onStudentLinkedToTeacher` في `functions/index.js`
- تشترك الطالب أوتوماتيك في `teacher_{teacherId}`

---

### **2️⃣ المدرس يرسل إشعار:**

**الشاشة:**
```
lib/features/notifications/presentation/screens/send_notification_screen.dart
```

**الخيارات:**

| الخيار | Topic | مين هيستلم |
|--------|-------|-----------|
| **طلابي فقط** | `teacher_{teacherId}` | الطلاب المرتبطين بالمدرس ده بس |
| **جميع المستخدمين** | `all_users` | كل الطلاب والمدرسين |

**Flow:**
```
1. المدرس يكتب الإشعار ويختار Target
   ↓
2. التطبيق يحفظ document في notifications collection:
   {
     senderRole: "teacher",
     senderId: "teacher_id",
     targetType: "my_students" أو "all_users",
     title: "اسم المدرس",
     body: "محتوى الإشعار"
   }
   ↓
3. Cloud Function (sendTeacherNotification) تتفعل:
   - تشوف targetType
   - تحدد الـ topic المناسب
   - تبعت FCM message للـ topic
   ↓
4. FCM تبعت الإشعار لكل الأجهزة المشتركة ✅
```

---

## 🔧 **Cloud Functions المستخدمة:**

### **1. sendTeacherNotification**
- **Trigger:** onCreate في notifications collection
- **الوظيفة:** إرسال الإشعار للـ topic المناسب
- **Input:** notification document
- **Output:** fcmSent: true/false, fcmMessageId, targetTopic

### **2. onStudentLinkedToTeacher**
- **Trigger:** onCreate في teacher_student_links
- **الوظيفة:** اشتراك الطالب في topic المدرس عند الربط
- **Input:** link document
- **Output:** subscription log in fcm_subscription_logs

### **3. subscribeExistingStudents** 🆕
- **Type:** HTTP Callable Function
- **الوظيفة:** اشتراك الطلاب القدامى في topics مدرسينهم
- **تُنفذ:** مرة واحدة فقط لحل مشكلة الطلاب القدامى
- **Output:** stats (totalStudents, subscribed, failed, noToken)

---

## 🛠️ **حل مشكلة الطلاب القدامى:**

### **المشكلة:**
الطلاب القدامى مش مشتركين في `teacher_{teacherId}` topics لأنهم معملوش restart للتطبيق بعد آخر deployment.

### **الحل:**

#### **Option 1: عبر Admin Dashboard (الأسهل)** ✅

1. سجل دخول كـ Admin
2. في Admin Dashboard، اضغط على زر **"إدارة إشعارات FCM"**
3. اضغط **"اشتراك الطلاب القدامى"**
4. انتظر النتيجة (هتظهر إحصائيات)

الشاشة موجودة في:
```
lib/features/admin/presentation/screens/fcm_management_screen.dart
```

#### **Option 2: عبر Firebase Console**

1. افتح: https://console.firebase.google.com/project/e-learning-24acd/functions
2. دور على function: `subscribeExistingStudents`
3. اضغط "Test function"
4. في Request body حط: `{"data": {}}`
5. اضغط "Run"

#### **Option 3: عبر Flutter Code**

```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> subscribeExistingStudents() async {
  final callable = FirebaseFunctions.instance
      .httpsCallable('subscribeExistingStudents');
  
  final result = await callable.call();
  print('Stats: ${result.data['stats']}');
}
```

---

## 📊 **Logs & Monitoring:**

### **1. FCM Subscription Logs:**
```
Collection: fcm_subscription_logs
Fields:
  - studentId
  - teacherId
  - topic (teacher_{teacherId})
  - action (subscribed/failed)
  - source (subscribeExistingStudents/onStudentLinkedToTeacher)
  - createdAt
```

### **2. Notification Documents:**
```
Collection: notifications
Fields:
  - senderId
  - senderName
  - senderRole (teacher)
  - targetType (my_students/all_users)
  - title
  - body
  - fcmSent (true/false)
  - fcmMessageId
  - targetTopic
  - fcmError (if any)
  - sentAt
```

### **3. Cloud Function Logs:**
```
Firebase Console → Functions → Logs
Filter by function name:
  - sendTeacherNotification
  - onStudentLinkedToTeacher
  - subscribeExistingStudents
```

---

## ✅ **Testing Checklist:**

### **Test 1: مدرس يبعت لطلابه:**
1. ✅ المدرس يفتح "إرسال إشعار"
2. ✅ يختار "طلابي فقط"
3. ✅ يكتب الرسالة ويرسل
4. ✅ شوف Firestore: fcmSent: true
5. ✅ الطلاب يستلموا الإشعار

### **Test 2: مدرس يبعت لكل الطلاب:**
1. ✅ المدرس يفتح "إرسال إشعار"
2. ✅ يختار "جميع المستخدمين"
3. ✅ يكتب الرسالة ويرسل
4. ✅ شوف Firestore: fcmSent: true, targetTopic: "all_users"
5. ✅ كل المستخدمين يستلموا الإشعار

### **Test 3: طالب جديد ينضم لمدرس:**
1. ✅ Admin يضيف طالب لمدرس
2. ✅ Cloud Function onStudentLinkedToTeacher تتفعل
3. ✅ شوف fcm_subscription_logs
4. ✅ الطالب يستلم إشعارات المدرس بعدها

### **Test 4: Existing Students Subscription:**
1. ✅ Admin يفتح "إدارة إشعارات FCM"
2. ✅ يضغط "اشتراك الطلاب القدامى"
3. ✅ شوف النتيجة (stats)
4. ✅ جرب ترسل إشعار "طلابي فقط"
5. ✅ الطلاب القدامى يستلموا الإشعار

---

## 🚀 **Deployment Status:**

| Item | Status | Location |
|------|--------|----------|
| **sendTeacherNotification** | ✅ Deployed | functions/index.js |
| **onStudentLinkedToTeacher** | ✅ Deployed | functions/index.js |
| **subscribeExistingStudents** | ✅ Deployed | functions/index.js |
| **send_notification_screen.dart** | ✅ Working | lib/features/notifications/.../send_notification_screen.dart |
| **fcm_management_screen.dart** | ✅ Created | lib/features/admin/.../fcm_management_screen.dart |
| **Admin Dashboard Button** | ✅ Added | lib/features/admin/.../admin_dashboard_screen.dart |

---

## 📝 **Notes:**

1. **Zero Firestore Reads:**
   - FCM Topics approach = zero Firestore reads للتوكنز
   - Scalable: يشتغل مع آلاف الطلاب بدون مشاكل

2. **Automatic Subscription:**
   - الطلاب الجدد بيشتركوا أوتوماتيك
   - مفيش حاجة يدوية مطلوبة

3. **Logs للتتبع:**
   - كل subscription مسجلة في fcm_subscription_logs
   - سهل tracking ومعرفة مين مشترك ومين لأ

4. **آمن:**
   - Cloud Functions بتتحقق من permissions
   - User لازم يكون authenticated

5. **مفيش App Update:**
   - كل الحلول server-side
   - المستخدمين مش محتاجين يعملوا update

---

## 🎉 **Final Result:**

بعد تطبيق كل الخطوات:
- ✅ المدرسين يقدروا يبعتوا إشعارات "لطلابي فقط"
- ✅ المدرسين يقدروا يبعتوا إشعارات "لجميع المستخدمين"
- ✅ الطلاب يستلموا الإشعارات بنجاح
- ✅ الطلاب الجدد يشتركوا أوتوماتيك
- ✅ النظام scalable ومستقر
- ✅ مفيش app updates مطلوبة 🚀

---

**Created:** December 20, 2026
**Status:** ✅ Complete & Ready
