# نظام اشتراكات الفيديوهات - Video Subscriptions System

## 📋 Overview

نظام لإدارة اشتراكات الفيديوهات للضيوف (غير الطلاب المسجلين) مع نظام أكواد تفعيل مربوطة بالأجهزة.

---

## 🎯 الأهداف الرئيسية

1. **إلغاء تسجيل الدخول بجوجل** - الاعتماد على QR Code فقط للطلاب
2. **نظام Access Types للـ Playlists** - تحديد من يشاهد أي playlist
3. **نظام الدفع والاشتراكات** - دفع خارجي + رفع صورة الإيصال
4. **أكواد التفعيل** - كود 8 أحرف/أرقام مربوط بجهاز واحد
5. **إدارة الاشتراكات** - للمدرس متابعة وإدارة الاشتراكات

---

## 👥 أنواع المستخدمين

### 1. طالب مسجل (Student)
- عنده QR Code
- مسجل عند المدرس في المجموعات
- الوصول يعتمد على علاقته بالمدرس

### 2. ضيف/غريب (Guest/Stranger)
- **بدون تسجيل دخول** أو **مسجل لكن مش طالب للمدرس**
- يشوف الـ playlists حسب الـ Access Type
- محتاج كود تفعيل للـ playlists المدفوعة

---

## 🔐 Access Types للـ Playlists

### 1. `FREE_FOR_ALL` (مجاني للكل)
- أي حد يشوفها (طلاب + ضيوف)
- مفتوحة بدون أي قيود

### 2. `FREE_FOR_STUDENTS` (مجاني للطلاب فقط)
- **الطلاب المسجلين**: مفتوحة
- **الضيوف**: مقفولة ومحتاجين كود تفعيل

### 3. `PAID_FOR_ALL` (مدفوعة للكل)
- **الطلاب**: مقفولة ومحتاجين كود تفعيل
- **الضيوف**: مقفولة ومحتاجين كود تفعيل

---

## 💰 نظام الدفع والاشتراكات

### مراحل الاشتراك:

#### 1. الضيف يضغط على Playlist مقفولة
يظهر له شاشة الاشتراك:

```
📺 الفصل الأول - الميكانيكا
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🔒 هذه القائمة مدفوعة

للاستفادة من الشرح المميز:
💵 السعر: 150 جنيه

📱 طرق الدفع:
• InstaPay: 01xxxxxxxxx
• Orange Cash: 01xxxxxxxxx
• Vodafone Cash: 01xxxxxxxxx

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[زر: قمت بالدفع - أرسل الإيصال]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

✅ عندك كود تفعيل؟

[حقل إدخال الكود]
[زر: تفعيل]

⚠️ عدد المحاولات المتبقية: 5
```

#### 2. خيارات الضيف:

**خيار أ: رفع إيصال الدفع**
- يضغط "قمت بالدفع"
- يطلب منه:
  - الاسم الثلاثي
  - رقم الهاتف
  - رفع صورة الإيصال
- يضغط "إرسال"

**خيار ب: إدخال كود التفعيل**
- إذا عنده الكود من قبل
- يكتبه مباشرة
- 5 محاولات فقط

---

## 🔔 نظام الإشعارات

### للمدرس:
```
🔔 طلب اشتراك جديد!

محمد أحمد علي طلب الاشتراك في:
📺 الفصل الأول - الميكانيكا

[عرض التفاصيل]
```

---

## 📱 صفحة اشتراكات الفيديوهات (للمدرس)

### الموقع:
قائمة "المزيد" > "اشتراكات الفيديوهات"

### التبويبات:

#### 1️⃣ قيد المراجعة (Pending)
```
┌─────────────────────────────────────┐
│ محمد أحمد علي                      │
│ 📱 01234567890                     │
│ 📺 الفصل الأول - الميكانيكا       │
│ 💵 150 جنيه                        │
│ 📅 منذ ساعتين                      │
│                                     │
│ [عرض الإيصال] [قبول] [رفض]       │
└─────────────────────────────────────┘
```

#### 2️⃣ نشط (Active)
```
┌─────────────────────────────────────┐
│ أحمد سعيد محمود                    │
│ 📱 01198765432                     │
│ 📺 الفصل الأول - الميكانيكا       │
│ 🔑 ABC123XY                        │
│ 📱 Samsung Galaxy A52              │
│ 📅 مفعّل منذ 3 أيام                │
│                                     │
│ [تفاصيل] [إيقاف] ◉ مفعّل          │
└─────────────────────────────────────┘
```

#### 3️⃣ موقوف (Disabled)
```
┌─────────────────────────────────────┐
│ فاطمة علي حسن                      │
│ 🔑 XYZ789AB                        │
│ ⚠️ تم الإيقاف منذ يومين            │
└─────────────────────────────────────┘
```

---

## 🔑 نظام أكواد التفعيل

### مواصفات الكود:
- **الطول**: 8 أحرف/أرقام
- **الصيغة**: `ABC12345` (حروف كبيرة + أرقام)
- **فريد**: لكل اشتراك
- **مربوط**: بجهاز واحد فقط

### آلية الربط بالجهاز:

#### البيانات المحفوظة:
```dart
{
  'code': 'ABC12345',
  'deviceId': 'unique_device_identifier',
  'deviceModel': 'Samsung Galaxy A52',
  'deviceOS': 'Android 12',
  'activatedAt': Timestamp,
  'ipAddress': '192.168.1.1', // اختياري
}
```

#### التحقق من الجهاز:
1. عند أول استخدام للكود → حفظ بيانات الجهاز
2. عند الاستخدام التالي → التحقق من مطابقة الجهاز
3. إذا جهاز مختلف → رفض + تقليل المحاولات

### Rate Limiting:
- **5 محاولات** كحد أقصى
- بعد 5 محاولات خاطئة → الكود يُقفل مؤقتاً (24 ساعة)
- عداد المحاولات يظهر للمستخدم

---

## 🗂️ Data Models

### 1. PlaylistSubscription

```dart
class PlaylistSubscription {
  final String id;
  final String teacherId;
  final String playlistId;
  final String playlistTitle;
  final double price;
  
  // معلومات المشترك
  final String subscriberName;
  final String subscriberPhone;
  
  // معلومات الدفع
  final String paymentReceiptUrl;
  final DateTime submittedAt;
  
  // كود التفعيل
  final String? activationCode; // null حتى يوافق المدرس
  final DateTime? approvedAt;
  final String? deviceId;
  final String? deviceModel;
  final String? deviceOS;
  final DateTime? activatedAt;
  
  // الحالة
  final SubscriptionStatus status; // pending, active, disabled, rejected
  final bool isActive;
  
  // Rate limiting
  final int failedAttempts;
  final DateTime? lockedUntil;
}

enum SubscriptionStatus {
  pending,    // في انتظار موافقة المدرس
  active,     // مفعّل ويعمل
  disabled,   // تم إيقافه من المدرس
  rejected,   // رفضه المدرس
}
```

### 2. تحديث Playlist Model

```dart
// إضافة السعر للـ Playlist
class Playlist {
  // ... الحقول الموجودة
  
  final double? price; // السعر (null إذا مجاني)
  final AccessType accessType;
}
```

---

## 🎨 UI Screens المطلوبة

### 1. **Playlist Lock Screen** (للضيوف)
- عرض معلومات الاشتراك
- خيارات الدفع
- نموذج رفع الإيصال
- حقل إدخال الكود
- عداد المحاولات

### 2. **Subscriptions Management Screen** (للمدرس)
- التبويبات الثلاثة
- قائمة الاشتراكات
- تفاصيل كل اشتراك
- أزرار القبول/الرفض/الإيقاف

### 3. **Subscription Details Dialog** (للمدرس)
- معلومات المشترك الكاملة
- صورة الإيصال بحجم كبير
- معلومات الجهاز
- تاريخ التفعيل
- زر إيقاف/تفعيل

---

## 🔄 User Flow

### Flow 1: ضيف يشترك لأول مرة

```
1. الضيف يفتح صفحة المدرس
2. يشوف قائمة الـ Playlists
3. يضغط على playlist مقفولة
   ↓
4. تظهر شاشة الاشتراك
5. يختار "قمت بالدفع"
   ↓
6. يملأ الاسم والهاتف
7. يرفع صورة الإيصال
8. يضغط "إرسال"
   ↓
9. إشعار للمدرس
10. المدرس يراجع ويوافق
    ↓
11. يُنشأ كود تفعيل تلقائياً
12. إشعار للمشترك بالكود (اختياري)
    ↓
13. المشترك يدخل الكود
14. يُربط بجهازه
15. يفتح الـ playlist ✅
```

### Flow 2: مشترك عنده كود

```
1. يفتح الـ playlist المقفولة
2. يختار "عندك كود؟"
   ↓
3. يدخل الكود
4. التحقق من:
   - الكود صحيح؟
   - الكود مفعّل؟
   - الجهاز يطابق؟
   ↓
5. نجح → فتح الـ playlist ✅
6. فشل → تقليل المحاولات
```

---

## 🛠️ Implementation Plan

### Phase 1: إزالة Google Sign In
- ✅ حذف dialog تسجيل الدخول
- ✅ حذف guest_register_screen
- ✅ التعامل مع الضيوف بدون تسجيل

### Phase 2: تحديث Access Control
- تحديث playlist_videos_screen
- إضافة check للطالب المسجل vs ضيف
- عرض الـ playlists حسب Access Type

### Phase 3: Subscription Models & Data
- إنشاء PlaylistSubscription model
- إضافة price للـ Playlist model
- Firestore collections setup

### Phase 4: Subscription Request Screen
- شاشة الاشتراك للضيوف
- نموذج رفع الإيصال
- حقل إدخال الكود
- Rate limiting logic

### Phase 5: Teacher Subscriptions Management
- صفحة اشتراكات الفيديوهات
- التبويبات الثلاثة
- موافقة/رفض الاشتراكات
- توليد أكواد التفعيل

### Phase 6: Activation Code System
- توليد الأكواد (8 أحرف)
- ربط بالجهاز (Device ID)
- التحقق من الكود
- Rate limiting (5 محاولات)

### Phase 7: Device Binding
- الحصول على Device ID
- حفظ معلومات الجهاز
- التحقق من مطابقة الجهاز

### Phase 8: Notifications
- إشعارات للمدرس (طلب جديد)
- إشعارات للمشترك (تم القبول)

---

## 📦 Dependencies المطلوبة

```yaml
dependencies:
  # للحصول على Device ID
  device_info_plus: ^latest
  
  # لرفع الصور
  image_picker: ^latest
  
  # للإشعارات
  firebase_messaging: ^latest
  
  # موجودة بالفعل
  cloud_firestore: ^latest
  firebase_storage: ^latest
```

---

## 🔥 Firestore Structure

```
playlists/{playlistId}
  - price: 150
  - accessType: "FREE_FOR_STUDENTS"
  - ...

playlist_subscriptions/{subscriptionId}
  - teacherId
  - playlistId
  - subscriberName
  - subscriberPhone
  - paymentReceiptUrl
  - status: "pending"
  - activationCode: null
  - ...

playlist_subscriptions/{subscriptionId}/activation
  - code: "ABC12345"
  - deviceId: "xxx"
  - deviceModel: "Samsung A52"
  - failedAttempts: 0
  - lockedUntil: null
```

---

## ✅ Next Steps

هل تريد البدء في التنفيذ؟ أقترح نبدأ بـ:
1. حذف نظام Google Sign In
2. تحديث Access Control للـ playlists
3. إنشاء الـ models والـ data structure

ولا عندك ترتيب تاني تحب نمشي عليه؟
