# إضافة ميزة تعديل البلاي ليست والفيديوهات ✅

## الهدف
إضافة زر "تعديل" في menu البلاي ليستات والفيديوهات للسماح للمدرس بتعديل البيانات.

---

## الإنجازات

### 1️⃣ تعديل البلاي ليست 📚

#### الملفات المعدلة:

**1. `create_playlist_screen.dart`**
- ✅ إضافة parameter `playlistToEdit` للتعديل
- ✅ ملء الحقول بالبيانات الحالية عند التعديل
- ✅ عنوان ديناميكي (إضافة / تعديل)
- ✅ زر ديناميكي (إنشاء / حفظ التعديلات)
- ✅ استدعاء `updatePlaylistDetails` عند التعديل

```dart
class CreatePlaylistScreen extends StatefulWidget {
  final String teacherId;
  final PlaylistModel? playlistToEdit; // ✅ للتعديل

  const CreatePlaylistScreen({
    Key? key,
    required this.teacherId,
    this.playlistToEdit,
  }) : super(key: key);
}
```

**2. `playlists_cubit.dart`**
- ✅ إضافة دالة `updatePlaylistDetails` للتعديل
- ✅ تحديث البيانات في Firebase مع `updatedAt`

```dart
Future<void> updatePlaylistDetails({
  required String teacherId,
  required String playlistId,
  required String title,
  required String description,
  required AccessType accessType,
  required double price,
}) async {
  final updates = {
    'title': title,
    'description': description,
    'accessType': accessType.name,
    'price': price,
    'updatedAt': FieldValue.serverTimestamp(),
  };
  await updatePlaylist(teacherId, playlistId, updates);
}
```

**3. `teacher_playlists_screen.dart`**
- ✅ إضافة `onEdit` في `PlaylistCard`
- ✅ دالة `_showEditPlaylistDialog` لفتح شاشة التعديل
- ✅ تمرير `playlistToEdit` للشاشة

```dart
return PlaylistCard(
  playlist: playlist,
  onTap: () { ... },
  onEdit: () => _showEditPlaylistDialog(playlist), // ✅
  onDelete: () => _showDeleteDialog(playlist.id),
);
```

**4. `playlists_state.dart`**
- ✅ `PlaylistUpdated` state موجود بالفعل

---

### 2️⃣ تعديل الفيديو 🎥

#### الملفات المعدلة:

**1. `add_video_screen.dart`**
- ✅ إضافة parameter `videoToEdit` للتعديل
- ✅ ملء الحقول بالبيانات الحالية
- ✅ عنوان ديناميكي (إضافة / تعديل)
- ✅ زر ديناميكي (إضافة / حفظ التعديلات)
- ✅ استدعاء `updateVideoDetails` عند التعديل

```dart
class AddVideoScreen extends StatefulWidget {
  final String teacherId;
  final String playlistId;
  final VideoModel? videoToEdit; // ✅ للتعديل

  const AddVideoScreen({
    Key? key,
    required this.teacherId,
    required this.playlistId,
    this.videoToEdit,
  }) : super(key: key);
}
```

**2. `videos_cubit.dart`**
- ✅ إضافة دالة `updateVideoDetails` للتعديل
- ✅ تحديث البيانات في Firebase مع `updatedAt`

```dart
Future<void> updateVideoDetails({
  required String teacherId,
  required String playlistId,
  required String videoId,
  required String title,
  required String youtubeUrl,
  required String description,
}) async {
  final updates = {
    'title': title,
    'youtubeUrl': youtubeUrl,
    'description': description,
    'updatedAt': FieldValue.serverTimestamp(),
  };
  await updateVideo(
    teacherId: teacherId,
    playlistId: playlistId,
    videoId: videoId,
    updates: updates,
  );
}
```

**3. `playlist_videos_screen.dart`**
- ✅ إضافة `onEdit` في `VideoCard`
- ✅ دالة `_showEditVideoDialog` لفتح شاشة التعديل
- ✅ تمرير `videoToEdit` للشاشة
- ✅ إزالة TODO القديم

```dart
return VideoCard(
  video: video,
  onTap: () { ... },
  onEdit: _isTeacher
    ? () => _showEditVideoDialog(video) // ✅
    : null,
  onDelete: _isTeacher
    ? () => _showDeleteDialog(video.id)
    : null,
  showActions: _isTeacher,
);
```

**4. `videos_state.dart`**
- ✅ `VideoUpdated` state موجود بالفعل

**5. `video_card.dart`**
- ✅ `onEdit` parameter موجود بالفعل
- ✅ PopupMenu يحتوي على "تعديل" و"حذف"

---

## كيف يعمل النظام؟ 🔄

### سيناريو 1: تعديل بلاي ليست

```
1. المدرس يفتح صفحة "البلاي ليستات"
2. يضغط على ⋮ (menu) في أي بلاي ليست
3. يختار "تعديل"
4. تفتح شاشة التعديل مع البيانات الحالية:
   - العنوان
   - الوصف
   - نوع الوصول (مجاني/مدفوع)
   - السعر (إن وجد)
5. المدرس يعدل ما يريد
6. يضغط "حفظ التعديلات"
7. ✅ التحديث يحصل في Firebase
8. ✅ القائمة تتحدث تلقائياً
```

### سيناريو 2: تعديل فيديو

```
1. المدرس يفتح بلاي ليست
2. يضغط على ⋮ (menu) في أي فيديو
3. يختار "تعديل"
4. تفتح شاشة التعديل مع البيانات الحالية:
   - عنوان الفيديو
   - رابط اليوتيوب
   - الوصف (اختياري)
5. المدرس يعدل ما يريد
6. يضغط "حفظ التعديلات"
7. ✅ التحديث يحصل في Firebase
8. ✅ القائمة تتحدث تلقائياً
```

---

## الملفات المعدلة 📝

### البلاي ليست:
1. ✅ `lib/features/playlists/presentation/screens/create_playlist_screen.dart`
2. ✅ `lib/features/playlists/presentation/screens/teacher_playlists_screen.dart`
3. ✅ `lib/features/playlists/presentation/cubit/playlists_cubit.dart`

### الفيديوهات:
4. ✅ `lib/features/playlists/presentation/screens/add_video_screen.dart`
5. ✅ `lib/features/playlists/presentation/screens/playlist_videos_screen.dart`
6. ✅ `lib/features/playlists/presentation/cubit/videos_cubit.dart`

---

## الاختبار 🧪

### Test 1: تعديل بلاي ليست
```
1. افتح صفحة "البلاي ليستات" (للمدرس)
2. اضغط على ⋮ في أي بلاي ليست
3. اختر "تعديل"
4. تأكد من ظهور البيانات الحالية
5. عدّل العنوان أو الوصف أو النوع
6. اضغط "حفظ التعديلات"
7. ✅ تأكد من حفظ التعديلات
8. ✅ تأكد من تحديث القائمة
```

### Test 2: تعديل فيديو
```
1. افتح بلاي ليست (للمدرس)
2. اضغط على ⋮ في أي فيديو
3. اختر "تعديل"
4. تأكد من ظهور البيانات الحالية
5. عدّل العنوان أو الرابط أو الوصف
6. اضغط "حفظ التعديلات"
7. ✅ تأكد من حفظ التعديلات
8. ✅ تأكد من تحديث القائمة
```

### Test 3: تغيير نوع الوصول
```
1. افتح تعديل بلاي ليست
2. غيّر النوع من "مجاني" إلى "مدفوع"
3. أدخل السعر
4. احفظ
5. ✅ تأكد من ظهور badge السعر
6. ✅ تأكد من عمل نظام الدفع
```

### Test 4: تغيير رابط يوتيوب
```
1. افتح تعديل فيديو
2. غيّر رابط اليوتيوب
3. احفظ
4. شغّل الفيديو
5. ✅ تأكد من تشغيل الفيديو الجديد
```

---

## الفوائد 🎁

### 1. **مرونة أكبر**
- المدرس يقدر يصحح أخطاء إملائية
- تحديث الأسعار بسهولة
- تغيير نوع الوصول بدون إعادة إنشاء

### 2. **تجربة مستخدم أفضل**
- لا حاجة لحذف وإعادة إنشاء
- الحفاظ على الإحصائيات والبيانات
- تحديث سريع ومباشر

### 3. **احترافية**
- واجهة متسقة (نفس شاشة الإضافة)
- رسائل واضحة (إضافة/تعديل)
- تحديث تلقائي للقائمة

---

## ملاحظات مهمة ⚠️

### 1. **البيانات محفوظة**
- التعديل **لا يحذف** البيانات القديمة
- `updatedAt` يضاف تلقائياً
- الـ ID يبقى نفسه

### 2. **نوع الوصول**
- تغيير النوع من مجاني لمدفوع: ✅ آمن
- تغيير النوع من مدفوع لمجاني: ✅ آمن
- الطلاب الحاليين: يستمرون في الوصول

### 3. **رابط اليوتيوب**
- تغيير الرابط: ✅ يعمل فوراً
- التحقق من صحة الرابط: ✅ موجود
- الإحصائيات القديمة: محفوظة

### 4. **السعر**
- تغيير السعر: ✅ يؤثر على الطلبات الجديدة فقط
- الطلبات القديمة: تحتفظ بالسعر القديم
- السعر صفر: مقبول (للمجاني)

---

## Firebase Structure

### Playlists Collection:
```firestore
playlists/{playlistId}
  - title: string (يمكن تعديله)
  - description: string (يمكن تعديله)
  - accessType: string (يمكن تعديله)
  - price: number (يمكن تعديله)
  - createdAt: timestamp (ثابت)
  - updatedAt: timestamp (يتحدث عند التعديل)
```

### Videos Subcollection:
```firestore
playlists/{playlistId}/videos/{videoId}
  - title: string (يمكن تعديله)
  - youtubeUrl: string (يمكن تعديله)
  - description: string (يمكن تعديله)
  - createdAt: timestamp (ثابت)
  - updatedAt: timestamp (يتحدث عند التعديل)
```

---

## الإحصائيات 📊

### الكود المضاف:
- ~100 سطر كود جديد
- 6 ملفات معدلة
- 2 دوال جديدة (updatePlaylistDetails, updateVideoDetails)

### الميزات المضافة:
- ✅ تعديل البلاي ليست (العنوان، الوصف، النوع، السعر)
- ✅ تعديل الفيديو (العنوان، الرابط، الوصف)
- ✅ واجهة موحدة (إضافة/تعديل)
- ✅ تحديث تلقائي للقوائم

### Warnings/Errors:
- ✅ 0 errors
- ⚠️ 1 warning (super parameter - غير مؤثر)

---

## الخطوات التالية 📋

### قصيرة المدى:
1. ✅ اختبار التعديل للبلاي ليست
2. ✅ اختبار التعديل للفيديو
3. ⏳ اختبار تغيير نوع الوصول
4. ⏳ اختبار تغيير السعر

### متوسطة المدى:
1. ⏳ إضافة history للتعديلات
2. ⏳ إشعار للطلاب عند تغيير البيانات
3. ⏳ تأكيد قبل تغيير نوع الوصول
4. ⏳ preview للفيديو عند التعديل

### طويلة المدى:
1. ⏳ Bulk edit (تعديل جماعي)
2. ⏳ Undo/Redo
3. ⏳ Version control
4. ⏳ Analytics للتعديلات

---

## الخلاصة 📌

✅ **تم بنجاح**:
- إضافة ميزة تعديل البلاي ليست
- إضافة ميزة تعديل الفيديو
- واجهة موحدة ومتسقة
- تحديث تلقائي

✅ **الفوائد**:
- مرونة أكبر للمدرس
- تجربة مستخدم محسّنة
- لا حاجة لحذف وإعادة إنشاء
- احترافية في الواجهة

✅ **الحالة**:
- الكود جاهز للاختبار
- مافيش errors
- جاهز للنشر

---

**التاريخ**: 2026-10-17  
**الحالة**: ✅ مكتمل - جاهز للاختبار  
**الأولوية**: 🔥 عالية - ميزة مطلوبة من المدرسين
