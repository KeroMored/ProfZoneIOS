# ميزة ضبط موضع الصورة في البانر

## الوصف
تم إضافة ميزة جديدة تسمح للأدمن بضبط موضع صورة المدرس في البانر الظاهر في الصفحة الرئيسية. عند اختيار الصورة، يمكن للأدمن تحريكها لأعلى أو لأسفل لضبط الجزء الذي سيظهر في البانر، ثم يحفظ هذا الموضع ليتم استخدامه في العرض الفعلي.

## الملفات المعدلة

### 1. Models
#### `lib/features/auth/data/models/teacher_profile_model.dart`
- إضافة حقل `photoAlignmentY` (قيمة من -1.0 إلى 1.0)
- تحديث `fromFirestore()` و `toFirestore()` و `props`

#### `lib/features/public_home/data/models/teacher_public_profile_model.dart`
- إضافة حقل `photoAlignmentY`
- تحديث كل الـ methods (fromFirestore, toFirestore, copyWith, props)

### 2. Admin Panel
#### `lib/features/admin/presentation/widgets/edit_teacher_dialog.dart`
- إضافة متغير `_photoAlignmentY` للحفاظ على قيمة الـ alignment
- تحديث `_showImagePreview()` لعرض البانر بنفس المقاسات (220px) مع slider للتحريك
- استخدام `StatefulBuilder` للتفاعل مع الـ slider
- إضافة زر "حفظ الموضع" و "إعادة ضبط"
- تمرير `photoAlignmentY` إلى `updateTeacher()`

#### `lib/features/admin/presentation/cubit/admin_cubit.dart`
- إضافة parameter `photoAlignmentY` إلى `updateTeacher()`
- تمرير القيمة إلى repository

#### `lib/features/admin/data/repositories/admin_repository.dart`
- إضافة parameter `photoAlignmentY` إلى abstract method و implementation
- حفظ القيمة في Firestore عند التحديث

### 3. Public Display
#### `lib/features/public_home/presentation/widgets/horizontal_teacher_banner.dart`
- استخدام `Transform.translate` لتطبيق الـ alignment
- قراءة `teacher.photoAlignmentY` واستخدامها في `Offset(0, photoAlignmentY * 150)`
- الصورة تعرض بنفس الموضع الذي تم ضبطه في preview

#### `lib/features/public_home/presentation/screens/teachers_by_subject_screen.dart`
- تطبيق نفس الـ Transform.translate على صور المدرسين في القائمة
- استخدام offset بمقدار `photoAlignmentY * 50` للصور الصغيرة (100x100)

#### `lib/features/public_home/presentation/screens/teacher_detail_view.dart`
- تطبيق Transform.translate على الصورة الدائرية للمدرس
- استخدام offset بمقدار `photoAlignmentY * 60` للصورة الدائرية

## كيفية الاستخدام

### للأدمن:
1. افتح صفحة تعديل المدرس من لوحة تحكم الأدمن
2. اضغط على أيقونة الكاميرا لاختيار صورة جديدة أو استخدم الصورة الموجودة
3. اضغط على زر "معاينة في البانر" (سيظهر تحت الصورة)
4. ستفتح نافذة معاينة تعرض البانر بنفس المقاسات (220px ارتفاع)
5. استخدم الـ slider لتحريك الصورة لأعلى (⬆️) أو لأسفل (⬇️)
6. الصورة ستتحرك فوراً لترى النتيجة
7. اضغط "حفظ الموضع" لحفظ التعديل
8. اضغط "حفظ التعديلات" في صفحة تعديل المدرس الرئيسية

### النتيجة:
- الصورة ستظهر في الصفحة الرئيسية (البانر) بنفس الموضع الذي تم ضبطه بالضبط
- المقاسات متطابقة 100% بين المعاينة والعرض الفعلي (220px)

## التفاصيل التقنية

### Alignment Values
- `-1.0` = أعلى الصورة
- `0.0` = منتصف الصورة (default)
- `1.0` = أسفل الصورة
- القيمة محفوظة في Firebase كـ `double`

### Display Implementation
```dart
// في البانر الرئيسي (220px height)
Transform.translate(
  offset: Offset(0, (teacher.photoAlignmentY ?? 0.0) * 150),
  child: Image(...
    fit: BoxFit.cover,
    width: double.infinity,
  ),
)

// في قائمة المدرسين (100x100)
Transform.translate(
  offset: Offset(0, (teacher.photoAlignmentY ?? 0.0) * 50),
  child: CachedNetworkImage(...
    fit: BoxFit.cover,
    width: double.infinity,
  ),
)

// في صفحة تفاصيل المدرس (صورة دائرية)
Transform.translate(
  offset: Offset(0, (teacher.photoAlignmentY ?? 0.0) * 60),
  child: CachedNetworkImage(...
    fit: BoxFit.cover,
    width: double.infinity,
  ),
)
```

### Preview Implementation
- نفس الكود المستخدم في العرض الفعلي
- ارتفاع ثابت 220px
- Slider بـ 40 قسم (divisions) للتحكم الدقيق
- عرض حي للتغييرات (real-time preview)

## الفوائد
1. **دقة عالية**: المعاينة بنفس المقاسات بالضبط
2. **سهولة الاستخدام**: slider بسيط وواضح
3. **تحكم كامل**: الأدمن يختار الجزء المناسب من الصورة
4. **جودة العرض**: الصور تظهر بشكل احترافي في البانر
5. **توافق تام**: نفس الـ positioning في كل الأماكن (الصفحة الرئيسية، قائمة المدرسين، صفحة المدرس)
6. **تناسق الحجم**: المقدار يتناسب مع حجم الصورة المعروضة

## ملاحظات
- القيمة الافتراضية 0.0 (منتصف الصورة) للمدرسين الحاليين
- يمكن إعادة ضبط الموضع في أي وقت
- التغيير يحفظ في Firebase ويظهر فوراً بعد refresh
- الميزة متوافقة مع cache-busting الموجود مسبقاً
