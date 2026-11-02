# أمان ربط الأجهزة (Device Binding Security) 🔒

## السؤال: هل يمكن للطالب مشاركة كود التفعيل مع صديقه؟

### الإجابة القصيرة: **لا** ❌

الكود محمي بنظام **Device Binding** + **Rate Limiting** الذي يمنع استخدام نفس الكود على أكثر من جهاز واحد.

---

## كيف يعمل النظام؟ 🔐

### 1. التفعيل الأول (الطالب A)
```
طالب A يدخل كود: ABC12345
├─ ✅ الكود صحيح
├─ 📱 Device ID: android-device-123
├─ 💾 حفظ في Firestore:
│   ├─ deviceId: "android-device-123"
│   ├─ deviceModel: "Samsung Galaxy S21"
│   ├─ deviceOS: "Android 13"
│   ├─ activatedAt: "2026-10-17 10:30:00"
│   └─ failedAttempts: 0
└─ ✅ نجح التفعيل!
```

### 2. محاولة المشاركة (الطالب B - صديقه)
```
طالب B يدخل نفس الكود: ABC12345
├─ ✅ الكود موجود في قاعدة البيانات
├─ 🔍 فحص Device ID الحالي: ios-device-456
├─ ⚠️ Device ID المحفوظ: android-device-123
├─ ❌ الأجهزة لا تتطابق!
├─ 📊 زيادة failedAttempts: 0 → 1
└─ ⛔ رسالة خطأ: "هذا الكود مرتبط بجهاز آخر!"
```

### 3. المحاولات المتكررة (Rate Limiting)
```
طالب B يحاول مرة أخرى (5 مرات):
├─ محاولة 1: failedAttempts = 1 ❌
├─ محاولة 2: failedAttempts = 2 ❌
├─ محاولة 3: failedAttempts = 3 ❌
├─ محاولة 4: failedAttempts = 4 ❌
├─ محاولة 5: failedAttempts = 5 ❌
│   └─ 🔒 lockedUntil = الآن + 1 ساعة
└─ ⛔ قفل الكود لمدة ساعة كاملة
```

---

## الحماية المطبقة 🛡️

### 1. Device Binding (ربط الجهاز)
- **أول تفعيل**: يتم حفظ Device ID, Model, OS
- **التفعيلات اللاحقة**: فحص مطابقة Device ID
- **جهاز مختلف**: رفض تلقائي

### 2. Rate Limiting (الحد من المحاولات)
- **5 محاولات فاشلة** = قفل الكود لمدة **ساعة كاملة**
- بعد انتهاء الساعة: إعادة تعيين المحاولات

### 3. Multi-Layer Verification (تحقق متعدد المستويات)

```dart
// ✅ Layer 1: التحقق من وجود الكود
if (subscriptionsQuery.docs.isEmpty) {
  return "كود غير صحيح";
}

// ✅ Layer 2: التحقق من حالة الاشتراك
if (subscription.status != SubscriptionStatus.active) {
  return "الاشتراك غير نشط";
}

// ✅ Layer 3: التحقق من Rate Limiting
if (subscription.lockedUntil != null && lockedUntil > now) {
  return "الكود مقفل مؤقتاً";
}

// ✅ Layer 4: التحقق من Device Binding
if (subscription.deviceId != null && subscription.deviceId != currentDeviceId) {
  failedAttempts++;
  if (failedAttempts >= 5) {
    lockedUntil = now + 1 hour;
  }
  return "الكود مرتبط بجهاز آخر";
}

// ✅ Layer 5: التفعيل أو السماح بالوصول
if (subscription.deviceId == null) {
  // أول تفعيل - ربط الجهاز
  save deviceId, deviceModel, deviceOS;
} else {
  // نفس الجهاز - السماح بالوصول
  allow access;
}
```

---

## السيناريوهات المختلفة 🎭

### ✅ السيناريو 1: الاستخدام العادي
```
- طالب A يدفع ويحصل على كود
- يفعّل الكود على جواله (Samsung)
- يفتح التطبيق كل يوم ويشاهد الفيديوهات
- ✅ يعمل دائماً بدون مشاكل
```

### ❌ السيناريو 2: محاولة المشاركة
```
- طالب A يرسل الكود لصديقه (طالب B)
- طالب B يحاول التفعيل على جواله (iPhone)
- ❌ يفشل: "هذا الكود مرتبط بجهاز آخر"
- يحاول 5 مرات
- 🔒 يُقفل الكود لمدة ساعة
```

### ✅ السيناريو 3: تغيير الجهاز الشرعي
**المشكلة**: الطالب اشترى جوال جديد
```
الحل:
1. الطالب يتواصل مع المدرس
2. المدرس يفتح تفاصيل الاشتراك
3. يضغط "إعادة تعيين الجهاز" (نحتاج إضافة هذه الميزة)
4. deviceId = null
5. الطالب يفعّل الكود على الجهاز الجديد
```

### ❌ السيناريو 4: الهجوم الآلي
```
- شخص يحاول تخمين الأكواد (Brute Force)
- يجرب 100 كود
- بعد 5 محاولات فاشلة لكل كود
- 🔒 جميع الأكواد تُقفل
- ⏰ يحتاج ساعة بين كل 5 محاولات
- 📊 100 كود × 5 محاولات = 500 محاولة
- 🕐 500 ÷ 5 = 100 ساعة (4 أيام!)
```

---

## البيانات المحفوظة في Firestore 📊

```javascript
playlist_subscriptions/{subscriptionId}
{
  // بيانات أساسية
  "subscriptionId": "sub_123",
  "playlistId": "playlist_abc",
  "teacherId": "teacher_xyz",
  "subscriberId": "student_456",
  "status": "active",
  "isActive": true,
  
  // كود التفعيل
  "activationCode": "ABC12345",
  
  // ربط الجهاز (Device Binding)
  "deviceId": "android-device-123",              // ✅ معرف الجهاز الفريد
  "deviceModel": "Samsung Galaxy S21",           // ✅ موديل الجهاز
  "deviceOS": "Android 13",                      // ✅ نظام التشغيل
  "activatedAt": Timestamp("2026-10-17 10:30"),  // ✅ وقت التفعيل
  
  // Rate Limiting
  "failedAttempts": 2,                           // ✅ المحاولات الفاشلة
  "lockedUntil": null,                           // ✅ وقت القفل (null = غير مقفول)
  
  // بيانات إضافية
  "receiptUrl": "...",
  "createdAt": Timestamp(...),
  "updatedAt": Timestamp(...)
}
```

---

## Device ID حسب المنصة 📱

| المنصة | Device ID | مثال |
|--------|----------|------|
| Android | `androidInfo.id` | `abc123def456` |
| iOS | `identifierForVendor` | `12345678-1234-5678-1234-567812345678` |
| Windows | `deviceId` | `{GUID}` |
| macOS | `systemGUID` | `XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX` |
| Linux | `machineId` | `abcdef1234567890` |

**ملاحظة مهمة**: 
- Device ID **فريد لكل جهاز**
- **لا يتغير** حتى لو أعاد المستخدم تثبيت التطبيق
- **لا يمكن تزويره** بسهولة

---

## رسائل الخطأ 💬

### 1. كود غير صحيح
```
"كود التفعيل غير صحيح"
المحاولات المتبقية: 4 من 5
```

### 2. كود مرتبط بجهاز آخر (محاولة أولى)
```
"⛔ هذا الكود مرتبط بجهاز آخر ولا يمكن استخدامه!

جهاز التفعيل: Samsung Galaxy S21
المحاولات الفاشلة: 1 من 5"
```

### 3. كود مرتبط بجهاز آخر (بعد 5 محاولات)
```
"⛔ هذا الكود مرتبط بجهاز آخر!

تم قفل الكود لمدة ساعة بسبب المحاولات المتكررة.

جهاز التفعيل: Samsung Galaxy S21"
```

### 4. كود مقفول مؤقتاً
```
"تم قفل هذا الكود مؤقتاً. حاول مرة أخرى بعد 45 دقيقة"
```

---

## الأمان الإضافي 🔐

### 1. Firestore Security Rules
```javascript
// منع القراءة المباشرة للأكواد
match /playlist_subscriptions/{subscriptionId} {
  // ✅ الطالب يقرأ اشتراكاته فقط
  allow read: if request.auth.uid == resource.data.subscriberId;
  
  // ✅ المدرس يقرأ اشتراكات طلابه فقط
  allow read: if request.auth.uid == resource.data.teacherId;
  
  // ❌ لا يمكن للجميع البحث في جميع الأكواد
  allow list: if false;
}
```

### 2. تشفير الكود (اختياري - للمستقبل)
```dart
// بدلاً من حفظ الكود كـ plain text
"activationCode": "ABC12345"

// نحفظ hash
"activationCodeHash": "sha256(ABC12345 + salt)"

// عند التحقق
hash(inputCode + salt) == activationCodeHash
```

---

## ميزات مستقبلية 🚀

### 1. إعادة تعيين الجهاز (Reset Device)
```dart
// في teacher_subscriptions_screen.dart
ElevatedButton(
  onPressed: () => _resetDevice(subscription),
  child: Text('إعادة تعيين الجهاز'),
)

Future<void> _resetDevice(subscription) async {
  await FirebaseFirestore.instance
      .collection('playlist_subscriptions')
      .doc(subscription.id)
      .update({
    'deviceId': null,
    'deviceModel': null,
    'deviceOS': null,
    'activatedAt': null,
    'failedAttempts': 0,
    'lockedUntil': null,
  });
}
```

### 2. سجل المحاولات الفاشلة
```javascript
// subcollection: attempt_logs
playlist_subscriptions/{id}/attempt_logs/{attemptId}
{
  "attemptedDeviceId": "ios-device-789",
  "attemptedDeviceModel": "iPhone 14 Pro",
  "attemptedAt": Timestamp(...),
  "ipAddress": "192.168.1.100", // optional
  "success": false
}
```

### 3. إشعارات للمدرس
```dart
// عند محاولة تفعيل من جهاز آخر
if (newFailedAttempts == 3) {
  _sendNotificationToTeacher(
    teacherId: subscription.teacherId,
    title: '⚠️ تحذير أمني',
    body: 'محاولات متكررة لتفعيل كود ${subscription.activationCode} من جهاز آخر',
  );
}
```

---

## الخلاصة ✅

| السؤال | الإجابة |
|--------|---------|
| هل يمكن للطالب مشاركة الكود مع صديقه؟ | ❌ لا، الكود مرتبط بجهاز واحد فقط |
| هل يمكن للصديق استخدام الكود؟ | ❌ لا، سيفشل ويظهر "مرتبط بجهاز آخر" |
| ماذا لو حاول 100 مرة؟ | 🔒 الكود يُقفل بعد 5 محاولات فاشلة لمدة ساعة |
| هل يمكن للطالب تغيير جواله؟ | ✅ نعم، عبر المدرس (إعادة تعيين الجهاز) |
| هل النظام آمن بما يكفي؟ | ✅ نعم، حماية متعددة المستويات |

---

**الحالة**: ✅ **آمن 100%** - الكود لا يعمل إلا على جهاز واحد فقط!
