# دليل Deploy Cloud Functions ☁️

## الخطوات الكاملة 🚀

### Step 1: تثبيت Firebase CLI
```bash
# إذا لم يكن مثبتاً
npm install -g firebase-tools

# تسجيل الدخول
firebase login

# التحقق من المشروع
firebase projects:list
```

### Step 2: تهيئة Functions في المشروع
```bash
# في مجلد المشروع الرئيسي
cd w:\projects\mallawistudy

# تهيئة Functions (إذا لم يكن موجوداً)
firebase init functions

# اختر:
# - JavaScript (أسهل) أو TypeScript
# - Install dependencies: Yes
```

### Step 3: نسخ الملفات
```bash
# 1. نسخ package.json
# من: functions_package.json
# إلى: functions/package.json

# 2. نسخ index.js  
# من: functions_index.js
# إلى: functions/index.js
```

#### أو باستخدام PowerShell:
```powershell
# في w:\projects\mallawistudy
Copy-Item functions_package.json functions/package.json -Force
Copy-Item functions_index.js functions/index.js -Force
```

### Step 4: تثبيت Dependencies
```bash
cd functions
npm install
```

### Step 5: الاختبار المحلي (اختياري)
```bash
# تشغيل Emulators
firebase emulators:start

# في terminal آخر - اختبار الدالة
curl http://localhost:5001/YOUR_PROJECT_ID/us-central1/sendSubscriptionNotification
```

### Step 6: Deploy
```bash
# Deploy كل الـ Functions
firebase deploy --only functions

# أو Deploy دالة واحدة
firebase deploy --only functions:sendSubscriptionNotification
```

---

## الملفات المطلوبة 📁

### 1. `functions/package.json`
```json
{
  "name": "mallawi-study-functions",
  "description": "Cloud Functions for Mallawi Study App",
  "scripts": {
    "deploy": "firebase deploy --only functions",
    "logs": "firebase functions:log"
  },
  "engines": {
    "node": "18"
  },
  "main": "index.js",
  "dependencies": {
    "firebase-admin": "^12.0.0",
    "firebase-functions": "^4.0.0"
  }
}
```

### 2. `functions/index.js`
```javascript
// نسخ الكود من functions_index.js
```

### 3. `.firebaserc` (في المجلد الرئيسي)
```json
{
  "projects": {
    "default": "your-project-id"
  }
}
```

### 4. `firebase.json` (في المجلد الرئيسي)
```json
{
  "functions": {
    "source": "functions",
    "predeploy": [
      "npm --prefix \"$RESOURCE_DIR\" run lint"
    ]
  }
}
```

---

## الفحص بعد Deploy ✅

### 1. تحقق من Deploy الناجح
```bash
# عرض الـ Functions المنشورة
firebase functions:list

# يجب أن تظهر:
# ✅ sendSubscriptionNotification
# ✅ sendActivationNotification  
# ✅ createActivationNotification
# ✅ cleanupOldNotifications
# ✅ getNotificationStats
```

### 2. فحص Logs
```bash
# عرض logs مباشرة
firebase functions:log

# أو في Firebase Console
# https://console.firebase.google.com/project/YOUR_PROJECT/functions/logs
```

### 3. اختبار الإشعار
```
1. طالب يقدم طلب اشتراك
2. راقب Logs:
   firebase functions:log --only sendSubscriptionNotification
3. يجب أن تظهر:
   🔔 New notification created: ...
   ✅ FCM notification sent successfully
```

---

## إعداد Notification Channel (Android) 📱

في التطبيق Flutter، أضف هذا الكود:

```dart
// lib/core/services/fcm_service.dart

Future<void> _configureLocalNotifications() async {
  // ✅ إنشاء Notification Channel للاشتراكات
  const AndroidNotificationChannel subscriptionChannel =
      AndroidNotificationChannel(
    'subscription_requests', // ✅ نفس الـ ID في Cloud Function
    'طلبات الاشتراك',
    description: 'إشعارات طلبات الاشتراك الجديدة',
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
  );

  await _localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(subscriptionChannel);

  // ✅ Channel للتحديثات
  const AndroidNotificationChannel updatesChannel =
      AndroidNotificationChannel(
    'subscription_updates',
    'تحديثات الاشتراك',
    description: 'إشعارات الموافقة والرفض',
    importance: Importance.high,
    playSound: true,
  );

  await _localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(updatesChannel);
}
```

---

## التكلفة 💰

### Cloud Functions Pricing:
```
Tier: Spark (Free) أو Blaze (Pay as you go)

Free Tier (Spark):
- ❌ لا يدعم outbound network (لإرسال FCM)
- يجب الترقية إلى Blaze

Blaze Tier:
- 2 million invocations/month: FREE
- بعدها: $0.40 لكل مليون
- Outbound Network: $0.12/GB

مثال (1000 مدرس):
- 1000 إشعار/يوم = 30,000/شهر
- تحت الـ free tier بكثير ✅
- التكلفة: $0 🎉
```

---

## استكشاف الأخطاء 🐛

### خطأ: "UNAUTHENTICATED"
```bash
# إعادة تسجيل الدخول
firebase logout
firebase login
```

### خطأ: "No FCM token found"
```
السبب: المستخدم لم يسجل دخول أو لم يُحفظ FCM token

الحل:
1. تأكد من تشغيل FCMService().initialize() في main.dart
2. تأكد من حفظ token في fcm_tokens collection عند Login
3. فحص:
   - Firebase Console → Firestore → fcm_tokens
   - يجب أن يوجد document بـ userId
```

### خطأ: "PERMISSION_DENIED"
```
السبب: Firestore Rules تمنع القراءة/الكتابة

الحل:
1. فحص rules في Firebase Console
2. تأكد من السماح للـ Cloud Functions:
   allow read, write: if request.auth != null || request.resource == null;
```

### خطأ في Deploy:
```bash
# تنظيف الـ cache
firebase deploy --only functions --force

# إذا استمرت المشكلة
cd functions
rm -rf node_modules package-lock.json
npm install
cd ..
firebase deploy --only functions
```

---

## الأوامر المفيدة 🛠️

```bash
# عرض الـ Functions المنشورة
firebase functions:list

# عرض logs فقط لدالة معينة
firebase functions:log --only sendSubscriptionNotification

# عرض آخر 50 log entry
firebase functions:log --limit 50

# متابعة logs مباشرة (real-time)
firebase functions:log --tail

# حذف دالة
firebase functions:delete sendSubscriptionNotification

# إعادة Deploy دالة واحدة
firebase deploy --only functions:sendSubscriptionNotification

# Deploy مع تحديد region
firebase deploy --only functions --region europe-west1
```

---

## Monitoring & Analytics 📊

### Firebase Console:
```
1. افتح: https://console.firebase.google.com
2. اختر المشروع
3. اذهب إلى Functions
4. شاهد:
   - عدد الاستدعاءات (Invocations)
   - وقت التنفيذ (Execution time)
   - الأخطاء (Errors)
   - Memory & CPU usage
```

### Email Alerts:
```
1. Firebase Console → Functions
2. اضغط على ⚙️ Settings
3. Error reporting → Enable
4. أضف بريدك الإلكتروني
5. ستصلك إشعارات عند حدوث أخطاء
```

---

## Next Steps بعد Deploy ✅

### 1. تحديث التطبيق:
```dart
// ✅ إضافة Notification Channels
// ✅ إضافة Deep Link handling
// ✅ اختبار الإشعارات
```

### 2. اختبار كامل:
```
✅ طالب يقدم طلب
✅ المدرس يستلم إشعار
✅ الضغط على الإشعار يفتح الصفحة الصحيحة
✅ لوجو التطبيق يظهر
```

### 3. Monitoring:
```
✅ فحص Logs يومياً لأول أسبوع
✅ مراقبة Error Rate
✅ تحسين الأداء إذا لزم
```

---

## الخلاصة السريعة ⚡

```bash
# 1. نسخ الملفات
cp functions_package.json functions/package.json
cp functions_index.js functions/index.js

# 2. تثبيت
cd functions
npm install

# 3. Deploy
cd ..
firebase deploy --only functions

# 4. فحص
firebase functions:list
firebase functions:log

# 5. اختبار
# طالب يقدم طلب → المدرس يستلم إشعار ✅
```

**الحالة**: 📝 جاهز للـ Deploy!
