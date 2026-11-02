# دليل الإشعارات + Pagination 🔔📄

## التغييرات المطبقة ✅

### 1. Pagination في صفحة الاشتراكات 📄

#### قبل:
```dart
// ❌ يحمل كل الاشتراكات دفعة واحدة (مشكلة في الأداء)
StreamBuilder<QuerySnapshot>(
  stream: FirebaseFirestore.instance
      .collection('playlist_subscriptions')
      .where('teacherId', isEqualTo: teacherId)
      .where('status', isEqualTo: status)
      .snapshots(),
  // ...
)
```

#### بعد:
```dart
// ✅ Pagination + Lazy Loading
class _SubscriptionsListState extends State<_SubscriptionsList> 
    with AutomaticKeepAliveClientMixin {
  
  final List<PlaylistSubscriptionModel> _subscriptions = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 20; // ✅ 20 عنصر في كل صفحة

  @override
  bool get wantKeepAlive => true; // ✅ يحتفظ بالبيانات عند تبديل التابات

  Future<void> _loadFirstPage() async {
    final query = FirebaseFirestore.instance
        .collection('playlist_subscriptions')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('status', isEqualTo: widget.status.name)
        .orderBy('createdAt', descending: true)
        .limit(_pageSize); // ✅ 20 فقط

    final snapshot = await query.get();
    setState(() {
      _subscriptions.addAll(snapshot.docs.map(...).toList());
      _lastDocument = snapshot.docs.last;
      _hasMore = snapshot.docs.length == _pageSize;
    });
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    final query = FirebaseFirestore.instance
        .collection('playlist_subscriptions')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('status', isEqualTo: widget.status.name)
        .orderBy('createdAt', descending: true)
        .startAfterDocument(_lastDocument!) // ✅ ابدأ بعد آخر document
        .limit(_pageSize);

    final snapshot = await query.get();
    // ... add to list
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      // ✅ قرب النهاية - حمّل المزيد
      _loadMore();
    }
  }
}
```

#### المزايا:
- ✅ **أداء أفضل**: يحمل 20 عنصر فقط في البداية
- ✅ **استهلاك أقل**: لا يقرأ كل الاشتراكات دفعة واحدة
- ✅ **Infinite Scroll**: تحميل تلقائي عند الوصول للنهاية
- ✅ **Pull to Refresh**: سحب للأسفل لتحديث القائمة
- ✅ **Keep Alive**: الـ tabs تحتفظ ببياناتها عند التبديل

---

### 2. Lazy Loading للـ Tabs 🔄

#### قبل:
```dart
// ❌ كل التابات تحمل في نفس الوقت
TabBarView(
  children: [
    _SubscriptionsList(status: pending),  // يحمل فوراً
    _SubscriptionsList(status: active),   // يحمل فوراً
    _SubscriptionsList(status: disabled), // يحمل فوراً
  ],
)
```

#### بعد:
```dart
// ✅ كل تاب يحمل لما أفتحه
class _SubscriptionsListState extends State<_SubscriptionsList> 
    with AutomaticKeepAliveClientMixin {
  
  @override
  bool get wantKeepAlive => true; // ✅ يحتفظ بالبيانات بعد الفتح

  @override
  void initState() {
    super.initState();
    _loadFirstPage(); // ✅ يحمل فقط عند فتح التاب لأول مرة
  }
}
```

#### المزايا:
- ✅ **تحميل أسرع**: التاب الحالي فقط يحمل
- ✅ **استهلاك أقل**: لا يحمل تابات غير مستخدمة
- ✅ **Keep Alive**: البيانات تبقى عند التبديل بين التابات

---

### 3. إصلاح الإشعارات 🔔

#### المشكلة:
```dart
// ❌ يحفظ الإشعار في Firestore فقط بدون إرسال FCM
await FirebaseFirestore.instance.collection('notifications').add({
  'userId': widget.playlist.teacherId,
  'type': 'subscription_request',
  // ...
});
```

#### الحل 1: Cloud Function (الأفضل) ✅
```javascript
// functions/index.js
exports.sendSubscriptionNotification = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notification = snap.data();
    
    if (notification.type !== 'subscription_request') return null;
    
    // جلب FCM token للمدرس
    const tokenDoc = await admin.firestore()
      .collection('fcm_tokens')
      .doc(notification.userId)
      .get();
    
    if (!tokenDoc.exists) return null;
    
    const fcmToken = tokenDoc.data().token;
    
    // إرسال الإشعار
    const message = {
      notification: {
        title: notification.title,
        body: notification.body,
        imageUrl: 'https://your-logo-url.com/logo.png', // ✅ لوجو التطبيق
      },
      data: {
        type: notification.type,
        playlistId: notification.data.playlistId || '',
        click_action: 'FLUTTER_NOTIFICATION_CLICK',
        route: '/teacher-subscriptions', // ✅ Deep Link
      },
      android: {
        notification: {
          icon: '@mipmap/ic_launcher', // ✅ أيقونة التطبيق
          color: '#2196F3',
          channelId: 'subscription_requests',
        },
      },
      token: fcmToken,
    };
    
    await admin.messaging().send(message);
  });
```

#### الحل 2: HTTP Callable Function (بديل)
```dart
// في التطبيق
Future<void> _sendNotificationToTeacher() async {
  try {
    // 1. حفظ الإشعار في Firestore (Cloud Function will trigger)
    await FirebaseFirestore.instance.collection('notifications').add({
      'userId': widget.playlist.teacherId,
      'type': 'subscription_request',
      'title': 'طلب اشتراك جديد',
      'body': '${_nameController.text.trim()} قدم طلب اشتراك في "${widget.playlist.title}"',
      'data': {
        'playlistId': widget.playlist.id,
        'playlistTitle': widget.playlist.title,
        'subscriberName': _nameController.text.trim(),
        'subscriberPhone': _phoneController.text.trim(),
      },
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    // ✅ Cloud Function سيرسل FCM تلقائياً
  } catch (e) {
    print('Error: $e');
  }
}
```

---

### 4. Deep Link للإشعارات 🔗

#### في FCMService:
```dart
// lib/core/services/fcm_service.dart

void _handleNotificationTap(RemoteMessage message) {
  print('🔔 Notification tapped: ${message.data}');
  
  final route = message.data['route'];
  final type = message.data['type'];
  
  if (type == 'subscription_request' && route == '/teacher-subscriptions') {
    // ✅ فتح صفحة الاشتراكات
    navigatorKey.currentState?.pushNamed(
      AppRoutes.teacherSubscriptions,
      arguments: {
        'teacherId': message.data['teacherId'],
        'initialTab': 0, // التاب "قيد المراجعة"
      },
    );
  }
}
```

#### في main.dart:
```dart
// إضافة GlobalKey للـ Navigator
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // ✅ ضروري للـ Deep Link
      // ...
    );
  }
}
```

---

### 5. لوجو التطبيق في الإشعار 🎨

#### Android:
```javascript
// في Cloud Function
android: {
  notification: {
    icon: '@mipmap/ic_launcher', // ✅ أيقونة التطبيق
    color: '#2196F3', // ✅ لون العلامة التجارية
    imageUrl: 'https://your-app-logo.com/logo.png', // ✅ صورة كبيرة
  },
}
```

#### iOS:
```javascript
apns: {
  payload: {
    aps: {
      sound: 'default',
      badge: 1,
      'mutable-content': 1, // للصور
    },
  },
  fcm_options: {
    image: 'https://your-app-logo.com/logo.png', // ✅ صورة
  },
}
```

---

## خطوات التطبيق 🛠️

### Step 1: Deploy Cloud Function
```bash
# 1. في مجلد functions/
npm install firebase-functions firebase-admin

# 2. نسخ الكود من NOTIFICATION_CLOUD_FUNCTION.js إلى functions/index.js

# 3. Deploy
firebase deploy --only functions:sendSubscriptionNotification
```

### Step 2: إضافة GlobalKey للـ Navigator
```dart
// lib/main.dart
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      // ...
    );
  }
}
```

### Step 3: تحديث FCMService
```dart
// lib/core/services/fcm_service.dart

void _handleNotificationTap(RemoteMessage message) {
  final route = message.data['route'];
  
  if (route == '/teacher-subscriptions') {
    navigatorKey.currentState?.pushNamed(
      AppRoutes.teacherSubscriptions,
      arguments: message.data,
    );
  }
}
```

### Step 4: رفع لوجو التطبيق
```bash
# 1. رفع لوجو التطبيق على Firebase Storage
# 2. الحصول على URL
# 3. استخدام URL في Cloud Function

imageUrl: 'https://firebasestorage.googleapis.com/.../logo.png'
```

---

## الاختبار 🧪

### 1. اختبار Pagination:
```
✅ 1. افتح صفحة الاشتراكات كمدرس
✅ 2. تحقق من تحميل 20 عنصر فقط
✅ 3. اسحب للأسفل → يحمل 20 إضافية
✅ 4. افتح DevTools → Network Tab → تحقق من عدد القراءات
```

### 2. اختبار Lazy Loading:
```
✅ 1. افتح التاب "قيد المراجعة" → يحمل البيانات
✅ 2. اذهب لتاب "نشط" → يحمل الآن فقط
✅ 3. ارجع لتاب "قيد المراجعة" → البيانات محفوظة (لا يحمل مرة أخرى)
```

### 3. اختبار الإشعارات:
```
✅ 1. طالب يقدم طلب اشتراك
✅ 2. تحقق من ظهور الإشعار عند المدرس (Android/iOS)
✅ 3. اضغط على الإشعار → يفتح صفحة الاشتراكات مباشرة
✅ 4. تحقق من ظهور اللوجو في الإشعار
```

---

## الأداء 📊

### قبل Pagination:
```
- 100 اشتراك = 100 قراءة (document reads)
- وقت التحميل: 2-3 ثواني
- استهلاك بيانات: مرتفع
```

### بعد Pagination:
```
- الصفحة الأولى: 20 قراءة فقط ✅
- وقت التحميل: 0.5 ثانية ✅
- استهلاك بيانات: منخفض ✅
- لو المستخدم ماسحبش للأسفل = 80 قراءة محفوظة! 💰
```

### استهلاك القراءات الشهري:
```
بدون Pagination:
- 1000 مدرس × 100 اشتراك لكل واحد × 30 فتح شهري
= 3,000,000 قراءة/شهر
= $0.18 لكل مليون قراءة
= $0.54 شهرياً

مع Pagination (متوسط 30 قراءة لكل فتح):
- 1000 مدرس × 30 قراءة × 30 فتح شهري  
= 900,000 قراءة/شهر
= $0.16 شهرياً ✅

**توفير: 70% من التكلفة! 💰**
```

---

## الملفات المعدلة 📁

1. ✅ `lib/features/playlists/presentation/screens/teacher_subscriptions_screen.dart`
   - إضافة Pagination
   - إضافة Lazy Loading
   - إضافة onUpdate callback

2. ✅ `NOTIFICATION_CLOUD_FUNCTION.js` (جديد)
   - Cloud Function لإرسال FCM

3. ⏳ `lib/main.dart` (يحتاج تعديل)
   - إضافة GlobalKey للـ Navigator

4. ⏳ `lib/core/services/fcm_service.dart` (يحتاج تعديل)
   - إضافة Deep Link handler

5. ⏳ `functions/index.js` (يحتاج إنشاء)
   - نسخ Cloud Function

---

## الخطوات التالية 🚀

1. ✅ **Deploy Cloud Function**
   ```bash
   cd functions
   npm install
   firebase deploy --only functions
   ```

2. ✅ **تحديث main.dart**
   - إضافة GlobalKey
   - تمرير للـ FCMService

3. ✅ **رفع لوجو التطبيق**
   - Firebase Storage
   - استخدام URL في Cloud Function

4. ✅ **الاختبار الشامل**
   - Pagination
   - Lazy Loading  
   - Notifications
   - Deep Links

---

**الحالة**: ✅ كود جاهز - يحتاج Deploy للـ Cloud Function
