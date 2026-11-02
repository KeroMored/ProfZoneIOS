# دليل Responsive Design الشامل

## 📱 نظرة عامة

تم بناء نظام **Responsive Design** كامل للتطبيق يضمن أن كل العناصر تتكيف تلقائياً مع أحجام الشاشات المختلفة (موبايل، تابلت، ديسكتوب).

---

## 🎯 الملفات الأساسية

### 1. ResponsiveHelper
**الموقع:** `lib/core/utils/responsive_helper.dart`

الأداة الأساسية للحصول على أحجام responsive.

```dart
import 'package:mallawistudy/core/utils/responsive_helper.dart';

// في أي Widget
context.wp(50)  // 50% من عرض الشاشة
context.hp(30)  // 30% من ارتفاع الشاشة
context.sp(16)  // حجم font responsive (16 للموبايل، 20.8 للتابلت، 24 للديسكتوب)
context.spacing(16)  // مسافة responsive (16 للموبايل، 24 للتابلت، 32 للديسكتوب)

// معرفة نوع الجهاز
context.isMobile    // true للموبايل
context.isTablet    // true للتابلت
context.isDesktop   // true للديسكتوب
context.deviceType  // DeviceType.mobile/tablet/desktop

// للـ Grid Layouts
context.responsive.gridColumns  // 2 للموبايل، 3 للتابلت، 4 للديسكتوب
```

### 2. ResponsiveTextStyles
**الموقع:** `lib/config/theme/responsive_text_styles.dart`

بديل responsive لـ AppTextStyles - يتكيف تلقائياً مع حجم الشاشة.

```dart
import 'package:mallawistudy/config/theme/responsive_text_styles.dart';

Text(
  'العنوان الرئيسي',
  style: context.textStyles.h1,  // حجم الخط يتكيف تلقائياً
)

Text(
  'النص العادي',
  style: context.textStyles.body,
)

Text(
  'الأزرار',
  style: context.textStyles.button,
)
```

**المتوفر:**
- `h1`, `h2`, `h3`, `h4`, `h5`, `h6` - العناوين
- `subtitle1`, `subtitle2` - العناوين الفرعية
- `body`, `bodySmall` - النصوص العادية
- `button` - نصوص الأزرار
- `caption` - النصوص الصغيرة
- `overline` - النصوص الصغيرة جداً

### 3. ResponsiveSpacing
**الموقع:** `lib/config/theme/responsive_spacing.dart`

بديل responsive لـ AppSpacing و AppRadius و AppIconSize.

```dart
import 'package:mallawistudy/config/theme/responsive_spacing.dart';

// المسافات
Padding(
  padding: EdgeInsets.all(context.spacing.md),  // 16 موبايل، 24 تابلت، 32 ديسكتوب
)

SizedBox(height: context.spacing.xl)  // 24 موبايل، 36 تابلت، 48 ديسكتوب

// الـ Border Radius
Container(
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(context.radius.md),
  ),
)

// أحجام الأيقونات
Icon(
  Icons.home,
  size: context.iconSize.md,  // 24 موبايل، 31.2 تابلت، 36 ديسكتوب
)
```

**المتوفر:**
- `spacing.xxs` (4px) → `spacing.huge` (64px)
- `radius.xxs` (4px) → `radius.xxxl` (32px)
- `iconSize.xxs` (12px) → `iconSize.huge` (96px)

### 4. ResponsiveConstants
**الموقع:** `lib/config/theme/responsive_constants.dart`

ثوابت responsive للأحجام المتكررة في التطبيق.

```dart
import 'package:mallawistudy/config/theme/responsive_constants.dart';

// صور المدرسين
Container(
  height: context.constants.teacherBannerHeight,  // 27% من ارتفاع الشاشة
)

// كروت المواد
GridView.builder(
  crossAxisCount: context.constants.subjectsGridColumns,  // 2 موبايل، 3 تابلت، 4 ديسكتوب
  childAspectRatio: context.constants.gridChildAspectRatio,
)

// الأزرار
ElevatedButton(
  style: ElevatedButton.styleFrom(
    minimumSize: Size(double.infinity, context.constants.buttonHeight),
  ),
)
```

---

## 🚀 كيفية التحويل للـ Responsive

### ❌ قبل (Fixed Sizes)

```dart
Container(
  width: 100,
  height: 200,
  padding: EdgeInsets.all(16),
  child: Text(
    'مرحباً',
    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
  ),
)
```

### ✅ بعد (Responsive)

```dart
Container(
  width: context.spacing(100),      // أو context.wp(30) لنسبة من الشاشة
  height: context.spacing(200),     // أو context.hp(25)
  padding: EdgeInsets.all(context.spacing.md),
  child: Text(
    'مرحباً',
    style: context.textStyles.h3,   // responsive تلقائياً
  ),
)
```

---

## 📋 قواعد التحويل

### 1. الأحجام الثابتة → Responsive

| كان | يصبح |
|-----|------|
| `width: 100` | `width: context.spacing(100)` أو `context.wp(30)` |
| `height: 200` | `height: context.spacing(200)` أو `context.hp(25)` |
| `size: Size(300, 50)` | `size: Size(context.wp(80), context.constants.buttonHeight)` |

### 2. المسافات والـ Padding

| كان | يصبح |
|-----|------|
| `padding: EdgeInsets.all(16)` | `padding: EdgeInsets.all(context.spacing.md)` |
| `SizedBox(height: 24)` | `SizedBox(height: context.spacing.xl)` |
| `margin: EdgeInsets.symmetric(horizontal: 20)` | `margin: EdgeInsets.symmetric(horizontal: context.spacing.lg)` |

### 3. أحجام الخطوط

| كان | يصبح |
|-----|------|
| `TextStyle(fontSize: 24)` | `context.textStyles.h3` |
| `TextStyle(fontSize: 16)` | `context.textStyles.body` |
| `TextStyle(fontSize: 14)` | `context.textStyles.bodySmall` |

### 4. الأيقونات

| كان | يصبح |
|-----|------|
| `Icon(Icons.home, size: 24)` | `Icon(Icons.home, size: context.iconSize.md)` |
| `Icon(Icons.play, size: 48)` | `Icon(Icons.play, size: context.iconSize.xl)` |

### 5. الـ Border Radius

| كان | يصبح |
|-----|------|
| `borderRadius: BorderRadius.circular(12)` | `borderRadius: BorderRadius.circular(context.radius.sm)` |
| `borderRadius: BorderRadius.circular(16)` | `borderRadius: BorderRadius.circular(context.radius.md)` |

### 6. الـ Grid Layouts

| كان | يصبح |
|-----|------|
| `crossAxisCount: 2` | `crossAxisCount: context.constants.subjectsGridColumns` |
| `childAspectRatio: 0.9` | `childAspectRatio: context.constants.gridChildAspectRatio` |
| `crossAxisSpacing: 16` | `crossAxisSpacing: context.spacing.md` |

---

## 🎨 أمثلة عملية

### مثال 1: كارت مادة

```dart
// ❌ قبل
Container(
  width: 160,
  height: 120,
  padding: EdgeInsets.all(12),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(16),
  ),
  child: Column(
    children: [
      Icon(Icons.book, size: 48),
      SizedBox(height: 8),
      Text('الرياضيات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
    ],
  ),
)

// ✅ بعد
Container(
  width: context.constants.subjectCardWidth,
  height: context.constants.subjectCardHeight,
  padding: EdgeInsets.all(context.spacing.sm),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(context.radius.md),
  ),
  child: Column(
    children: [
      Icon(Icons.book, size: context.constants.subjectIconSize),
      SizedBox(height: context.spacing.xs),
      Text('الرياضيات', style: context.textStyles.h5),
    ],
  ),
)
```

### مثال 2: زر أساسي

```dart
// ❌ قبل
ElevatedButton(
  style: ElevatedButton.styleFrom(
    minimumSize: Size(double.infinity, 52),
    padding: EdgeInsets.symmetric(horizontal: 24),
  ),
  child: Text('تسجيل الدخول', style: TextStyle(fontSize: 16)),
)

// ✅ بعد
ElevatedButton(
  style: ElevatedButton.styleFrom(
    minimumSize: Size(double.infinity, context.constants.buttonHeight),
    padding: EdgeInsets.symmetric(horizontal: context.spacing.xl),
  ),
  child: Text('تسجيل الدخول', style: context.textStyles.button),
)
```

### مثال 3: ListView مع spacing

```dart
// ❌ قبل
ListView.separated(
  padding: EdgeInsets.all(16),
  itemBuilder: (context, index) => ListTile(
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    leading: Icon(Icons.person, size: 24),
    title: Text('الاسم', style: TextStyle(fontSize: 16)),
  ),
  separatorBuilder: (_, __) => SizedBox(height: 12),
)

// ✅ بعد
ListView.separated(
  padding: EdgeInsets.all(context.spacing.md),
  itemBuilder: (context, index) => ListTile(
    contentPadding: EdgeInsets.symmetric(
      horizontal: context.spacing.sm,
      vertical: context.spacing.xs,
    ),
    leading: Icon(Icons.person, size: context.iconSize.md),
    title: Text('الاسم', style: context.textStyles.subtitle1),
  ),
  separatorBuilder: (_, __) => SizedBox(height: context.spacing.sm),
)
```

### مثال 4: شاشة كاملة

```dart
// ❌ قبل
Scaffold(
  body: Padding(
    padding: EdgeInsets.all(16),
    child: Column(
      children: [
        SizedBox(height: 48),
        Text('العنوان', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
        SizedBox(height: 24),
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ],
    ),
  ),
)

// ✅ بعد
Scaffold(
  body: Padding(
    padding: EdgeInsets.all(context.spacing.md),
    child: Column(
      children: [
        SizedBox(height: context.spacing.xxxl),
        Text('العنوان', style: context.textStyles.h1),
        SizedBox(height: context.spacing.xl),
        Container(
          height: context.hp(25),  // 25% من ارتفاع الشاشة
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(context.radius.md),
          ),
        ),
      ],
    ),
  ),
)
```

---

## 📐 نسب التكبير حسب الجهاز

### Fonts & Icons (sp)
- **Mobile (< 600px):** 1x
- **Tablet (600-900px):** 1.3x
- **Desktop (> 900px):** 1.5x

### Spacing & Padding (spacing)
- **Mobile (< 600px):** 1x
- **Tablet (600-900px):** 1.5x
- **Desktop (> 900px):** 2x

### Grid Columns
- **Mobile:** 2 أعمدة
- **Tablet:** 3 أعمدة
- **Desktop:** 4 أعمدة

---

## 🛠️ خطوات تحويل شاشة للـ Responsive

### 1. أضف الـ imports

```dart
import 'package:mallawistudy/core/utils/responsive_helper.dart';
import 'package:mallawistudy/config/theme/responsive_text_styles.dart';
import 'package:mallawistudy/config/theme/responsive_spacing.dart';
import 'package:mallawistudy/config/theme/responsive_constants.dart';
```

### 2. استبدل الأحجام الثابتة

ابحث عن:
- `width: [رقم]`
- `height: [رقم]`
- `fontSize: [رقم]`
- `size: [رقم]`
- `padding: EdgeInsets...`
- `margin: EdgeInsets...`

واستبدلها بالـ responsive equivalents.

### 3. استبدل الـ TextStyle

ابحث عن:
- `TextStyle(fontSize:...)`
- `AppTextStyles.h1/h2/body/etc`

واستبدلها بـ:
- `context.textStyles.h1/h2/body/etc`

### 4. استبدل الـ Grid Layouts

ابحث عن:
- `crossAxisCount: 2`
- `childAspectRatio: 0.9`

واستبدلها بـ:
- `crossAxisCount: context.constants.subjectsGridColumns`
- `childAspectRatio: context.constants.gridChildAspectRatio`

### 5. اختبر على أجهزة مختلفة

استخدم **device_preview** لاختبار الشاشة على:
- iPhone 13
- iPad Pro
- Desktop (Web)

---

## 🎯 الأولويات في التحويل

### **المرحلة 1: الأساسيات (تمت ✅)**
- ✅ ResponsiveHelper
- ✅ ResponsiveTextStyles
- ✅ ResponsiveSpacing
- ✅ ResponsiveConstants

### **المرحلة 2: الصفحات الرئيسية (التالي)**
1. `public_home_screen.dart` - الصفحة الرئيسية
2. `teacher_dashboard_screen.dart` - لوحة تحكم المدرس
3. `student_dashboard_screen.dart` - لوحة تحكم الطالب
4. `admin_dashboard_screen.dart` - لوحة تحكم الأدمن

### **المرحلة 3: صفحات المواد والفيديوهات**
- `subjects_screen.dart`
- `teachers_by_subject_screen.dart`
- `groups_screen.dart`
- `videos_screen.dart`
- `video_player_screen.dart`

### **المرحلة 4: صفحات المستخدم**
- `login_screen.dart`
- `register_screen.dart`
- `profile_screen.dart`
- `settings_screen.dart`

### **المرحلة 5: Widgets المشتركة**
- `horizontal_teacher_banner.dart`
- `subject_card.dart`
- `group_card.dart`
- `video_card.dart`

---

## 📊 الإحصائيات المتوقعة

- **عدد الملفات المتأثرة:** ~100+ ملف
- **عدد الـ Widgets:** ~500+ widget
- **الوقت المتوقع:** 2-3 أسابيع (تدريجي)

---

## ✅ Checklist للمطورين

عند تحويل أي شاشة، تأكد من:

- [ ] استبدال كل `width: [رقم]` بـ responsive
- [ ] استبدال كل `height: [رقم]` بـ responsive
- [ ] استبدال كل `fontSize` بـ `context.textStyles`
- [ ] استبدال كل `padding/margin` بـ `context.spacing`
- [ ] استبدال كل `Icon(size:)` بـ `context.iconSize`
- [ ] استبدال كل `borderRadius` بـ `context.radius`
- [ ] استبدال `crossAxisCount` في الـ Grids
- [ ] اختبار على موبايل وتابلت وديسكتوب
- [ ] التأكد من عدم overflow على أي جهاز
- [ ] التأكد من وضوح النصوص على كل الأحجام

---

## 🎓 نصائح مهمة

1. **استخدم wp/hp للنسب:** للعناصر التي تعتمد على حجم الشاشة (banners، images)
2. **استخدم spacing للأحجام الثابتة:** للعناصر التي لها حجم منطقي (buttons، cards)
3. **استخدم constants للأحجام المتكررة:** لا تكرر نفس الحسابات
4. **اختبر باستمرار:** استخدم device_preview بعد كل تعديل
5. **كن متسقاً:** استخدم نفس الأسلوب في كل الملفات

---

## 🚨 أخطاء شائعة يجب تجنبها

### ❌ خطأ 1: خلط Fixed مع Responsive
```dart
// ❌ خطأ
Container(
  width: 100,  // fixed
  height: context.spacing(200),  // responsive
)

// ✅ صح
Container(
  width: context.spacing(100),  // responsive
  height: context.spacing(200),  // responsive
)
```

### ❌ خطأ 2: استخدام AppTextStyles بدل ResponsiveTextStyles
```dart
// ❌ خطأ
Text('مرحباً', style: AppTextStyles.h1)  // fixed size

// ✅ صح
Text('مرحباً', style: context.textStyles.h1)  // responsive
```

### ❌ خطأ 3: نسيان context في الـ stateless functions
```dart
// ❌ خطأ - لا يمكن استخدام context خارج build
final height = context.spacing(100);  // Error!

Widget build(BuildContext context) {
  return Container(height: height);
}

// ✅ صح
Widget build(BuildContext context) {
  final height = context.spacing(100);  // OK
  return Container(height: height);
}
```

---

## 📞 الدعم

إذا واجهت أي مشكلة في التحويل للـ Responsive:
1. تأكد من import الملفات الصحيحة
2. تأكد من وجود BuildContext
3. استخدم device_preview للاختبار
4. راجع الأمثلة في هذا الدليل

---

**تم إنشاء هذا الدليل في:** 17 أكتوبر 2026
**الإصدار:** 1.0
**الحالة:** المرحلة الأولى مكتملة ✅
