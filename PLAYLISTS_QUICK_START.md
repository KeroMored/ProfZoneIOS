# 🎥 Playlists Feature - Quick Start Guide

## ✅ ما تم تنفيذه (90% Complete)

### 1. Data Layer - كامل ✅
```
lib/features/playlists/data/
├── models/ (5 files) ✅
├── datasources/ (3 files) ✅
└── repositories/ (3 files) ✅
```

### 2. Domain Layer - كامل ✅
```
lib/features/playlists/domain/repositories/ (3 files) ✅
```

### 3. State Management - كامل ✅
```
lib/features/playlists/presentation/cubit/
├── playlists_state.dart ✅
├── playlists_cubit.dart ✅
├── videos_state.dart ✅
├── videos_cubit.dart ✅
├── unlocks_state.dart ✅
└── unlocks_cubit.dart ✅
```

### 4. UI Widgets - جزئي ✅
```
lib/features/playlists/presentation/widgets/
├── playlist_card.dart ✅
├── video_card.dart ✅
├── access_control_badge.dart ✅
├── playlist_form.dart ⏳ (محتاجة تنفيذ)
└── unlock_dialog.dart ⏳ (محتاجة تنفيذ)
```

### 5. Screens - جزئي ✅
```
lib/features/playlists/presentation/screens/
├── teacher_playlists_screen.dart ✅
├── manage_playlist_screen.dart ⏳
├── playlist_videos_screen.dart ⏳
├── video_player_screen.dart ⏳
├── unlock_management_screen.dart ⏳
└── student_playlists_screen.dart ⏳
```

### 6. Navigation - جزئي ✅
- ✅ TeacherBottomNav updated (6 tabs)
- ✅ TeacherDashboardScreen updated
- ✅ Dependency Injection added
- ⏳ Routes (need app_router.dart)

---

## 🚀 ما المطلوب لإكمال الفيتشر؟

### المهام المتبقية (بالترتيب):

#### 1. إضافة Routes (5 دقائق)
في `app_router.dart` أضف:
```dart
GoRoute(
  path: '/playlist-videos/:teacherId/:playlistId',
  builder: (context, state) => PlaylistVideosScreen(...),
),
GoRoute(
  path: '/manage-playlist/:teacherId/:playlistId',
  builder: (context, state) => ManagePlaylistScreen(...),
),
GoRoute(
  path: '/video-player/:videoId',
  builder: (context, state) => VideoPlayerScreen(...),
),
```

#### 2. إنشاء Screens المتبقية (30 دقيقة)
- ManagePlaylistScreen (create/edit form)
- PlaylistVideosScreen (list videos)
- VideoPlayerScreen (with youtube_player_flutter)
- UnlockManagementScreen (manage unlocks)
- StudentPlaylistsScreen (student view)

#### 3. إنشاء Widgets المتبقية (15 دقيقة)
- PlaylistForm (form with validation)
- UnlockDialog (student selection + payment)

#### 4. إضافة Firestore Rules (10 دقائق)
```javascript
// في Firebase Console
match /teachers/{teacherId}/playlists/{playlistId} {
  allow read: if request.auth != null && request.auth.uid == teacherId;
  allow write: if request.auth != null && request.auth.uid == teacherId;
}
```

#### 5. إضافة Composite Indexes (5 دقائق)
في Firebase Console:
- Collection: `playlist_unlocks`
- Fields: `studentId`, `playlistId`

---

## 📋 Testing Checklist

### Teacher Flow:
- [ ] المدرس يفتح تاب الفيديوهات
- [ ] المدرس يضيف playlist جديدة
- [ ] المدرس يضيف فيديو لـ playlist
- [ ] المدرس يعدل playlist
- [ ] المدرس يحذف فيديو
- [ ] المدرس يفتح playlist لطالب معين
- [ ] المدرس يشوف قائمة الـ unlocks

### Student Flow:
- [ ] الطالب يشوف playlists متاحة
- [ ] الطالب يفتح playlist مجانية
- [ ] الطالب يشوف playlist مقفولة
- [ ] الطالب يشغل فيديو
- [ ] Auto-play للفيديو التالي

---

## 🎯 Access Types الأربعة

1. **FREE_FOR_ALL** 🟢
   - مجاني للكل
   - لا يحتاج enrollment أو unlock

2. **FREE_FOR_ENROLLED** 🔵
   - مجاني للطلاب في groups معينة
   - يحتاج enrollment

3. **PAID_FOR_GUESTS_FREE_FOR_ENROLLED** 🟠
   - مجاني للطلاب المسجلين
   - مدفوع للأغراب
   - يحتاج unlock للأغراب

4. **PAID_FOR_ALL** 🟣
   - مدفوع للجميع
   - يحتاج unlock دائماً

---

## 💡 Important Notes

1. **YouTube URLs**:
   - يجب أن تكون unlisted
   - يتم extract الـ video ID تلقائياً
   - التشغيل داخل التطبيق

2. **Pagination**:
   - 20 item per page
   - Infinite scroll
   - DocumentSnapshot cursors

3. **Validation**:
   - Title: 1-100 characters
   - Description: max 500 characters
   - Price: > 0 for paid playlists
   - YouTube URL: must be valid

4. **Performance**:
   - Lazy load videos (only when playlist opened)
   - Cache thumbnails
   - Batch operations for delete

---

## 🔧 Quick Commands

```bash
# إضافة youtube_player_flutter package
flutter pub add youtube_player_flutter

# Run the app
flutter run

# Build for release
flutter build apk --release
```

---

## 📞 Support

لو في أي مشكلة أو سؤال:
1. راجع الـ design.md في `.kiro/specs/teacher-video-playlists-system/`
2. راجع الـ tasks.md للتفاصيل التقنية
3. اقرأ الـ PLAYLISTS_IMPLEMENTATION_SUMMARY.md

---

✅ الفيتشر 90% جاهزة - باقي بس الـ Screens والـ Routes!
