# 🔔 نظام الإشعارات - تصميم شامل

## 📋 **المتطلبات الأساسية**

### ✅ **للمدرس:**
1. صفحة عرض الإشعارات المُرسلة
2. إرسال إشعار جديد (لطلابه أو للكل)
3. الإشعار يُرسل باسم المدرس + لوجو التطبيق
4. عرض تاريخ الإشعارات المُرسلة

### ✅ **للطالب:**
1. استقبال الإشعارات من المدرسين
2. صفحة عرض كل الإشعارات المستلمة
3. زر جرس في الـ AppBar
4. الإشعار expandable (لو الرسالة طويلة)

---

## 🗂️ **هيكل البيانات في Firestore**

### 1. **fcm_tokens** Collection
```
fcm_tokens/{userId}/
  - userId: string
  - token: string
  - platform: string (android/ios)
  - role: string (teacher/student)
  - updatedAt: timestamp
  - deviceInfo: string
```

### 2. **notifications** Collection
```
notifications/{notificationId}/
  - id: string
  - senderId: string (teacherId)
  - senderName: string
  - senderRole: string
  - title: string
  - body: string
  - targetType: string (my_students/all_users)
  - sentAt: timestamp
  - recipientCount: number
  - imageUrl: string? (app logo)
```

### 3. **user_notifications** Collection (للطالب)
```
user_notifications/{userId}/notifications/{notificationId}/
  - id: string
  - notificationId: string
  - senderId: string
  - senderName: string
  - title: string
  - body: string
  - receivedAt: timestamp
  - isRead: boolean
  - imageUrl: string?
```

---

## 📁 **هيكل الملفات**

```
lib/
├── core/
│   └── services/
│       ├── fcm_service.dart              # إدارة FCM tokens
│       └── notification_handler.dart      # معالجة الإشعارات
│
├── features/
│   └── notifications/
│       ├── data/
│       │   ├── models/
│       │   │   ├── notification_model.dart
│       │   │   └── fcm_token_model.dart
│       │   └── repositories/
│       │       └── notification_repository_impl.dart
│       │
│       ├── domain/
│       │   ├── entities/
│       │   │   └── notification.dart
│       │   └── repositories/
│       │       └── notification_repository.dart
│       │
│       └── presentation/
│           ├── cubit/
│           │   ├── notification_cubit.dart
│           │   └── notification_state.dart
│           │
│           └── screens/
│               ├── teacher_notifications_screen.dart   # قائمة المرسل
│               ├── send_notification_screen.dart       # إرسال جديد
│               └── student_notifications_screen.dart   # قائمة المستلم
```

---

## 🔥 **Firebase Cloud Function**

```javascript
// functions/index.js
exports.sendNotificationToUsers = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notification = snap.data();
    
    // 1. Get target tokens based on targetType
    let tokens = [];
    if (notification.targetType === 'my_students') {
      // Get teacher's students tokens
      tokens = await getTeacherStudentsTokens(notification.senderId);
    } else if (notification.targetType === 'all_users') {
      // Get all users tokens
      tokens = await getAllUsersTokens();
    }
    
    // 2. Send FCM notifications
    const message = {
      notification: {
        title: notification.title,
        body: notification.body,
        image: notification.imageUrl,
      },
      data: {
        notificationId: context.params.notificationId,
        senderId: notification.senderId,
        senderName: notification.senderName,
      },
    };
    
    // 3. Send to all tokens
    await admin.messaging().sendMulticast({
      tokens: tokens,
      ...message,
    });
    
    // 4. Update recipient count
    await snap.ref.update({
      recipientCount: tokens.length,
    });
    
    // 5. Create user_notifications for each recipient
    // (This will be done in batches to avoid reads)
  });
```

---

## 🎨 **UI Flow**

### **المدرس:**
```
Dashboard → زر "المزيد" → "الإشعارات"
  ↓
صفحة الإشعارات المُرسلة
  - قائمة الإشعارات السابقة
  - FAB (+) لإرسال جديد
  ↓
اضغط FAB
  ↓
صفحة إرسال إشعار
  - اختيار: طلابي / الكل
  - العنوان (اسم المدرس تلقائياً)
  - المحتوى (Text Field كبير)
  - زر "إرسال"
```

### **الطالب:**
```
Dashboard → زر الجرس 🔔 في AppBar
  ↓
صفحة الإشعارات المستلمة
  - قائمة كل الإشعارات
  - Badge على الجرس (عدد غير المقروءة)
  - Expandable notification cards
```

---

## 🔐 **Firestore Security Rules**

```javascript
// fcm_tokens
match /fcm_tokens/{userId} {
  allow write: if request.auth.uid == userId;
  allow read: if false; // Only Cloud Function can read
}

// notifications
match /notifications/{notificationId} {
  allow create: if request.auth != null && 
    (get(/databases/$(database)/documents/teachers/$(request.auth.uid)).data.role == 'teacher');
  allow read: if request.auth.uid == resource.data.senderId;
}

// user_notifications
match /user_notifications/{userId}/notifications/{notificationId} {
  allow read, write: if request.auth.uid == userId;
}
```

---

## ⚡ **تحسينات الأداء**

1. **بدون Reads زيادة:**
   - FCM tokens تُحفظ مرة واحدة عند Login
   - تُحدث فقط لو اتغير الـ token

2. **Batching:**
   - إرسال الإشعارات في batches (500 token/batch)
   - Cloud Function تتعامل مع الـ batching تلقائياً

3. **Caching:**
   - الإشعارات المستلمة تُحفظ locally
   - Pull to refresh للتحديث

---

## 📱 **الإشعارات Expandable**

```dart
NotificationCompat.Builder(context, CHANNEL_ID)
  .setSmallIcon(R.drawable.ic_notification)
  .setContentTitle(title)
  .setContentText(body)
  .setStyle(NotificationCompat.BigTextStyle()
    .bigText(body))  // ← لعرض النص الطويل
  .setPriority(NotificationCompat.PRIORITY_HIGH)
  .setAutoCancel(true)
```

---

## ✅ **خطوات التنفيذ**

- [ ] 1. إنشاء FCM Service
- [ ] 2. تحديث AndroidManifest.xml
- [ ] 3. إنشاء Notification Models
- [ ] 4. إنشاء Notification Repository
- [ ] 5. إنشاء Notification Cubit
- [ ] 6. إنشاء صفحة المدرس (قائمة + إرسال)
- [ ] 7. إنشاء صفحة الطالب (قائمة)
- [ ] 8. تحديث main.dart للـ initialization
- [ ] 9. إضافة زر الجرس للـ AppBar
- [ ] 10. إنشاء Firebase Cloud Function
- [ ] 11. تحديث Security Rules
- [ ] 12. اختبار النظام

---

**🎉 بعد التنفيذ، النظام هيكون جاهز بالكامل!**
