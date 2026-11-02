# 🔔 نظام الإشعارات - دليل شامل

## 📋 **نظرة عامة:**

نظام إشعارات احترافي متكامل يسمح للمدرسين بإرسال إشعارات فورية للطلاب باستخدام Firebase Cloud Messaging (FCM) و Cloud Functions.

---

## 🎯 **المميزات:**

### **للمدرسين:**
- ✅ إرسال إشعارات لطلابهم فقط
- ✅ إرسال إشعارات لجميع المستخدمين
- ✅ عرض قائمة الإشعارات المُرسلة
- ✅ معرفة عدد المستلمين لكل إشعار
- ✅ واجهة سهلة وبسيطة

### **للطلاب:**
- ✅ استلام إشعارات فورية (Push Notifications)
- ✅ Badge على أيقونة الجرس (عدد الإشعارات غير المقروءة)
- ✅ عرض الإشعارات في التطبيق
- ✅ إشعارات قابلة للتوسع (Expandable)
- ✅ علامة "جديد" للإشعارات غير المقروءة
- ✅ تاريخ ووقت الاستلام

---

## 🏗️ **البنية المعمارية:**

### **1. Frontend (Flutter):**

```
lib/
├── core/
│   └── services/
│       └── fcm_service.dart           # إدارة FCM
├── features/
│   └── notifications/
│       ├── data/
│       │   └── models/
│       │       └── notification_model.dart
│       └── presentation/
│           └── screens/
│               ├── send_notification_screen.dart          # للمدرسين
│               ├── teacher_notifications_screen.dart      # للمدرسين
│               └── student_notifications_screen.dart      # للطلاب
```

### **2. Backend (Firebase Cloud Functions):**

```
functions/
├── index.js           # Cloud Function رئيسية
├── package.json       # Dependencies
└── node_modules/      # المكتبات
```

### **3. Database (Firestore Collections):**

```
Firestore
├── fcm_tokens/                    # FCM Tokens
│   └── {userId}/
│       ├── userId
│       ├── token
│       ├── platform
│       ├── role
│       └── updatedAt
│
├── notifications/                  # الإشعارات المُرسلة
│   └── {notificationId}/
│       ├── senderId
│       ├── senderName
│       ├── title
│       ├── body
│       ├── targetType
│       ├── sentAt
│       └── recipientCount
│
└── user_notifications/             # الإشعارات المُستلمة
    └── {userId}/
        └── notifications/
            └── {notificationId}/
                ├── notificationId
                ├── senderId
                ├── senderName
                ├── title
                ├── body
                ├── receivedAt
                └── isRead
```

---

## 🔄 **دورة حياة الإشعار:**

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│  1️⃣ المدرس يكتب إشعار ويضغط "إرسال"                       │
│     ├─ يختار: طلابي فقط / جميع المستخدمين                  │
│     └─ يكتب المحتوى (10-500 حرف)                          │
│                                                             │
│  2️⃣ التطبيق يحفظ في Firestore                              │
│     ├─ Collection: notifications                            │
│     ├─ Fields: senderId, title, body, targetType...        │
│     └─ Auto-generated ID                                    │
│                                                             │
│  3️⃣ Cloud Function تُطلق تلقائياً (onCreate trigger)        │
│     ├─ تستقبل notificationId                               │
│     └─ تقرأ بيانات الإشعار                                 │
│                                                             │
│  4️⃣ Function تحدد المستهدفين                               │
│     ├─ إذا "my_students": تجلب طلاب المدرس                │
│     └─ إذا "all_users": تجلب جميع المستخدمين              │
│                                                             │
│  5️⃣ Function تجلب FCM Tokens                               │
│     ├─ من collection: fcm_tokens                           │
│     ├─ حسب userId المستهدفين                              │
│     └─ تتحقق من صلاحية الـ tokens                          │
│                                                             │
│  6️⃣ Function ترسل FCM Multicast                            │
│     ├─ دفعات من 500 token (حد FCM)                        │
│     ├─ تحتوي: title, body, data, android config           │
│     └─ معالجة الفشل وحذف tokens غير صالحة                 │
│                                                             │
│  7️⃣ Function تحفظ في user_notifications                    │
│     ├─ لكل مستخدم: subcollection                           │
│     ├─ Fields: notificationId, title, body, isRead...      │
│     └─ دفعات من 500 (حد Firestore batch)                  │
│                                                             │
│  8️⃣ Function تحدث recipientCount                           │
│     ├─ في notification الأصلية                            │
│     └─ عدد المستخدمين الذين استلموا الإشعار                │
│                                                             │
│  9️⃣ الطلاب يستلمون Push Notification                       │
│     ├─ إذا التطبيق مفتوح: Local Notification              │
│     ├─ إذا التطبيق في Background: System Notification     │
│     └─ إذا التطبيق مغلق: System Notification              │
│                                                             │
│  🔟 Badge على أيقونة الجرس يُحدث تلقائياً                  │
│     ├─ عدد الإشعارات غير المقروءة                         │
│     └─ Real-time stream من Firestore                       │
│                                                             │
│  1️⃣1️⃣ الطالب يفتح التطبيق                                 │
│     ├─ يرى Badge على الجرس                                │
│     ├─ يضغط على الجرس                                     │
│     └─ يفتح StudentNotificationsScreen                     │
│                                                             │
│  1️⃣2️⃣ الطالب يرى الإشعارات                                │
│     ├─ مرتبة حسب التاريخ (الأحدث أولاً)                   │
│     ├─ علامة "جديد" للإشعارات غير المقروءة               │
│     ├─ Expandable cards للرسائل الطويلة                   │
│     └─ اسم المدرس + المحتوى + التاريخ                      │
│                                                             │
│  1️⃣3️⃣ الطالب يضغط على إشعار                              │
│     ├─ الإشعار يتوسع (إذا كان طويلاً)                     │
│     ├─ يتحدث isRead إلى true                              │
│     └─ Badge يقل بمقدار 1                                  │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 🛠️ **الإعداد والتثبيت:**

### **1. Dependencies (pubspec.yaml):**

```yaml
dependencies:
  firebase_core: ^3.8.1
  firebase_messaging: ^15.1.5
  flutter_local_notifications: ^18.0.1
  cloud_firestore: ^5.5.2
  device_info_plus: ^11.2.0
```

### **2. Android Configuration:**

#### **AndroidManifest.xml:**
```xml
<!-- Permissions -->
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.VIBRATE" />

<!-- FCM Service -->
<service
    android:name="com.google.firebase.messaging.FirebaseMessagingService"
    android:exported="false">
    <intent-filter>
        <action android:name="com.google.firebase.MESSAGING_EVENT" />
    </intent-filter>
</service>

<!-- Default notification channel -->
<meta-data
    android:name="com.google.firebase.messaging.default_notification_channel_id"
    android:value="high_importance_channel" />
```

### **3. Firebase Configuration:**

#### **firebase.json:**
```json
{
  "functions": {
    "source": "functions",
    "runtime": "nodejs20"
  },
  "firestore": {
    "rules": "firestore.rules"
  }
}
```

#### **.firebaserc:**
```json
{
  "projects": {
    "default": "e-learning-24acd"
  }
}
```

---

## 🚀 **التشغيل:**

### **الخطوة 1: تثبيت Firebase CLI**

```bash
npm install -g firebase-tools
```

### **الخطوة 2: تسجيل الدخول**

```bash
firebase login
```

### **الخطوة 3: رفع Cloud Function**

```bash
cd W:\projects\mallawistudy
firebase deploy --only functions
```

### **الخطوة 4: بناء التطبيق**

```bash
flutter build apk --debug
```

---

## 📊 **Firestore Rules:**

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // FCM Tokens - المستخدم يكتب فقط، Cloud Function تقرأ فقط
    match /fcm_tokens/{userId} {
      allow write: if request.auth != null && request.auth.uid == userId;
      allow read: if false; // Only Cloud Functions
    }
    
    // Notifications - الجميع يكتب ويقرأ
    match /notifications/{notificationId} {
      allow create: if request.auth != null;
      allow read: if request.auth != null;
      allow update: if false; // Only Cloud Functions
      allow delete: if false;
    }
    
    // User Notifications - كل مستخدم يقرأ ويحدث خاصته فقط
    match /user_notifications/{userId}/notifications/{notificationId} {
      allow read, update: if request.auth != null && request.auth.uid == userId;
      allow create: if false; // Only Cloud Functions
      allow delete: if false;
    }
  }
}
```

---

## 🔍 **استكشاف الأخطاء:**

### **المشكلة 1: الإشعارات لا تصل**

**الأسباب المحتملة:**
1. ❌ Cloud Function غير مرفوعة
2. ❌ FCM Tokens غير محفوظة
3. ❌ Firestore Rules تمنع القراءة/الكتابة
4. ❌ أذونات الإشعارات مرفوضة

**الحلول:**
```bash
# 1. تحقق من رفع Function
firebase functions:list

# 2. تحقق من Tokens في Firestore
# افتح: Firebase Console → Firestore → fcm_tokens

# 3. تحقق من Rules
firebase deploy --only firestore:rules

# 4. تحقق من Logs
firebase functions:log --only sendNotificationToUsers
```

---

### **المشكلة 2: Badge لا يحدث**

**السبب:** Stream غير متصل بشكل صحيح

**الحل:**
1. تحقق من وجود StreamBuilder في student_dashboard_screen.dart
2. تحقق من استعلام Firestore:
```dart
FirebaseFirestore.instance
  .collection('user_notifications')
  .doc(userId)
  .collection('notifications')
  .where('isRead', isEqualTo: false)
  .snapshots()
```

---

### **المشكلة 3: Cloud Function تفشل**

**التحقق من Logs:**
```bash
firebase functions:log --only sendNotificationToUsers
```

**الأخطاء الشائعة:**
- `Permission denied` → أعد تسجيل الدخول
- `Billing required` → فعّل Blaze Plan
- `Build failed` → أعد تثبيت dependencies

---

## 📈 **الأداء والتحسين:**

### **FCM Limits:**
- ✅ 500 tokens per multicast request
- ✅ Function ترسل في دفعات تلقائياً
- ✅ معالجة الـ tokens الفاشلة وحذفها

### **Firestore Limits:**
- ✅ 500 operations per batch write
- ✅ Function تكتب في دفعات تلقائياً
- ✅ استخدام Indexes للاستعلامات السريعة

### **Cost Optimization:**
- ✅ Cloud Functions: أول 2 مليون استدعاء مجاناً
- ✅ Firestore: أول 50K reads/day مجاناً
- ✅ FCM: مجاني بالكامل (بدون حدود)

---

## 🧪 **الاختبار:**

### **Test Case 1: إرسال لطلاب المدرس**

1. سجل دخول كمدرس
2. اذهب إلى: المزيد → الإشعارات → (+)
3. اختر: "طلابي فقط"
4. اكتب رسالة: "اختبار للطلاب"
5. اضغط "إرسال"
6. تحقق من Logs في Firebase Console
7. سجل دخول كطالب (من طلاب هذا المدرس)
8. تحقق من استلام الإشعار

**النتيجة المتوقعة:**
✅ الطلاب المرتبطون بالمدرس يستلمون الإشعار فقط

---

### **Test Case 2: إرسال لجميع المستخدمين**

1. سجل دخول كمدرس
2. اذهب إلى: المزيد → الإشعارات → (+)
3. اختر: "جميع المستخدمين"
4. اكتب رسالة: "إشعار عام للجميع"
5. اضغط "إرسال"
6. تحقق من Logs
7. سجل دخول كطالب (أي طالب)
8. تحقق من استلام الإشعار

**النتيجة المتوقعة:**
✅ جميع المستخدمين (مدرسين وطلاب) يستلمون الإشعار

---

### **Test Case 3: Badge Counter**

1. أرسل 3 إشعارات
2. سجل دخول كطالب
3. تحقق من Badge على الجرس (يجب أن يظهر 3)
4. اضغط على الجرس
5. افتح إشعار واحد
6. ارجع للـ Dashboard
7. تحقق من Badge (يجب أن يكون 2)

**النتيجة المتوقعة:**
✅ Badge يقل تلقائياً عند قراءة الإشعارات

---

### **Test Case 4: Expandable Notifications**

1. أرسل إشعار طويل (أكثر من 100 حرف)
2. سجل دخول كطالب
3. اضغط على الجرس
4. الإشعار يظهر مختصر مع "... اقرأ المزيد"
5. اضغط على الإشعار
6. يتوسع الإشعار ويظهر كامل النص

**النتيجة المتوقعة:**
✅ الإشعارات الطويلة قابلة للتوسع

---

## 📚 **الموارد والمراجع:**

### **Firebase Documentation:**
- [Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)
- [Cloud Functions](https://firebase.google.com/docs/functions)
- [Firestore](https://firebase.google.com/docs/firestore)

### **Flutter Packages:**
- [firebase_messaging](https://pub.dev/packages/firebase_messaging)
- [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications)
- [cloud_firestore](https://pub.dev/packages/cloud_firestore)

### **ملفات التوثيق:**
- `حل_مشكلة_الإشعارات_النهائي.md`
- `خطوات_رفع_Cloud_Function_بالصور.md`
- `أوامر_سريعة_Firebase.md`
- `📱_حالة_نظام_الإشعارات.md`

---

## 👥 **المساهمة:**

تم تطوير هذا النظام بالكامل مع:
- ✅ Clean Architecture
- ✅ Best Practices
- ✅ Error Handling
- ✅ Performance Optimization
- ✅ Comprehensive Logging

---

## 📄 **الترخيص:**

هذا النظام جزء من تطبيق MallawiStudy التعليمي.

---

## 🎉 **النتيجة:**

✅ **نظام إشعارات احترافي كامل**
✅ **Real-time notifications**
✅ **Scalable architecture**
✅ **Production ready**

---

**📱 جاهز للاستخدام!**
