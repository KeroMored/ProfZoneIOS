# دليل Uniform Scaling - نفس النسب على كل الأجهزة

## 🎯 الفكرة الأساسية

**المشكلة القديمة:**
- Responsive design كان بيغير النسب على أجهزة مختلفة
- كونتينر 100x200 (نسبة 1:2) على الموبايل
- كونتينر 160x280 (نسبة 1:1.75) على التابلت ❌ **النسبة اتغيرت!**

**الحل الجديد:**
- **Uniform Scaling** - كل حاجة بتكبر بنفس النسبة بالضبط
- كونتينر 100x200 (نسبة 1:2) على الموبايل ✅
- كونتينر 150x300 (نسبة 1:2) على التابلت ✅ **نفس النسبة بالضبط!**
- كونتينر 200x400 (نسبة 1:2) على الديسكتوب ✅ **نفس النسبة بالضبط!**

---

## 📐 معامل التكبير الموحد (Scale Factor)

### النظام الجديد:

```
📱 Mobile:    scaleFactor = 1.0   (الأساس)
📱 Tablet:    scaleFactor = 1.5   (كل حاجة × 1.5)
🖥️ Desktop:   scaleFactor = 2.0   (كل حاجة × 2.0)
```

### مثال عملي:

```dart
// كونتينر على الموبايل
Container(
  width: context.scale(100),   // 100 × 1.0 = 100
  height: context.scale(200),  // 200 × 1.0 = 200
  // النسبة = 1:2 ✅
)

// نفس الكونتينر على التابلت
Container(
  width: context.scale(100),   // 100 × 1.5 = 150
  height: context.scale(200),  // 200 × 1.5 = 300
  // النسبة = 1:2 ✅ نفس النسبة بالضبط!
)

// نفس الكونتينر على الديسكتوب
Container(
  width: context.scale(100),   // 100 × 2.0 = 200
  height: context.scale(200),  // 200 × 2.0 = 400
  // النسبة = 1:2 ✅ نفس النسبة بالضبط!
)
```

---

## 🛠️ كيفية الاستخدام

### 1. الأحجام الثابتة - استخدم `context.scale()`

```dart
// ❌ قبل - أحجام ثابتة
Container(
  width: 100,
  height: 200,
  padding: EdgeInsets.all(16),
)

// ✅ بعد - uniform scaling
Container(
  width: context.scale(100),   // كل الأجهزة نفس النسبة
  height: context.scale(200),  // كل الأجهزة نفس النسبة
  padding: EdgeInsets.all(context.scale(16)),
)
```

### 2. الخطوط - استخدم `context.sp()`

```dart
// ❌ قبل
Text('مرحباً', style: TextStyle(fontSize: 16))

// ✅ بعد - نفس معامل التكبير
Text('مرحباً', style: TextStyle(fontSize: context.sp(16)))
// موبايل: 16 × 1.0 = 16
// تابلت: 16 × 1.5 = 24
// ديسكتوب: 16 × 2.0 = 32
```

### 3. استخدم `context.textStyles` (موصى به)

```dart
// ✅ الأفضل - text styles جاهزة
Text('مرحباً', style: context.textStyles.body)
Text('العنوان', style: context.textStyles.h3)
Text('الزر', style: context.textStyles.button)
```

### 4. المسافات - استخدم `context.spacing`

```dart
// ✅ استخدم spacing classes
Padding(padding: EdgeInsets.all(context.spacing.md))  // 16 → 24 → 32
SizedBox(height: context.spacing.xl)  // 24 → 36 → 48

// أو استخدم scale() للقيم الخاصة
SizedBox(height: context.scale(20))  // 20 → 30 → 40
```

### 5. الأيقونات

```dart
// ✅ استخدم iconSize classes
Icon(Icons.home, size: context.iconSize.md)  // 24 → 36 → 48

// أو استخدم sp() للأحجام الخاصة
Icon(Icons.home, size: context.sp(28))  // 28 → 42 → 56
```

### 6. Border Radius

```dart
// ✅ استخدم radius classes
BorderRadius.circular(context.radius.md)  // 16 → 24 → 32

// أو استخدم scale() للأحجام الخاصة
BorderRadius.circular(context.scale(20))  // 20 → 30 → 40
```

---

## 📋 قواعد مهمة

### ✅ افعل:

1. **استخدم `scale()` لكل الأحجام الثابتة:**
   ```dart
   width: context.scale(100)
   height: context.scale(200)
   padding: context.scale(16)
   ```

2. **استخدم `sp()` للخطوط:**
   ```dart
   fontSize: context.sp(16)
   ```

3. **حافظ على النسب:**
   ```dart
   // نسبة 1:2 على كل الأجهزة
   width: context.scale(100),
   height: context.scale(200),
   ```

### ❌ لا تفعل:

1. **لا تخلط fixed مع scaled:**
   ```dart
   // ❌ خطأ - النسبة هتتغير
   width: 100,  // fixed
   height: context.scale(200),  // scaled
   ```

2. **لا تستخدم أرقام ثابتة:**
   ```dart
   // ❌ خطأ - مش هيتكيف مع الأجهزة
   fontSize: 16
   padding: EdgeInsets.all(16)
   ```

3. **لا تغير النسب يدوياً:**
   ```dart
   // ❌ خطأ - النسبة هتختلف على التابلت
   width: context.scale(100),
   height: context.isMobile ? context.scale(200) : context.scale(250),
   ```

---

## 🎨 أمثلة كاملة

### مثال 1: كارت مادة

```dart
Container(
  width: context.scale(160),   // 160 → 240 → 320
  height: context.scale(140),  // 140 → 210 → 280
  // النسبة 160:140 ثابتة على كل الأجهزة ✅
  padding: EdgeInsets.all(context.spacing.sm),  // 12 → 18 → 24
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(context.radius.md),  // 16 → 24 → 32
  ),
  child: Column(
    children: [
      Icon(
        Icons.book,
        size: context.iconSize.xl,  // 48 → 72 → 96
      ),
      SizedBox(height: context.spacing.xs),  // 8 → 12 → 16
      Text(
        'الرياضيات',
        style: context.textStyles.h5,  // fontSize يكبر بنفس النسبة
      ),
    ],
  ),
)
```

**النتيجة:**
- موبايل: 160x140، icon 48، font حسب h5
- تابلت: 240x210، icon 72، font أكبر بـ 1.5x
- ديسكتوب: 320x280، icon 96، font أكبر بـ 2x
- **النسب كلها ثابتة!** ✅

### مثال 2: صورة مدرس في Banner

```dart
Container(
  width: double.infinity,
  height: context.scale(220),  // 220 → 330 → 440
  child: ClipRRect(
    borderRadius: BorderRadius.circular(context.radius.md),
    child: Image.network(
      teacher.photoUrl,
      fit: BoxFit.cover,  // نفس الـ fit على كل الأجهزة
    ),
  ),
)
```

**النتيجة:**
- موبايل: ارتفاع 220
- تابلت: ارتفاع 330 (1.5×)
- ديسكتوب: ارتفاع 440 (2×)
- **الصورة تظهر بنفس النسبة!** ✅

### مثال 3: زر

```dart
ElevatedButton(
  style: ElevatedButton.styleFrom(
    minimumSize: Size(
      double.infinity,
      context.scale(52),  // 52 → 78 → 104
    ),
    padding: EdgeInsets.symmetric(
      horizontal: context.spacing.xl,  // 24 → 36 → 48
    ),
  ),
  child: Text(
    'تسجيل الدخول',
    style: context.textStyles.button,
  ),
)
```

**النتيجة:**
- موبايل: ارتفاع 52، padding 24
- تابلت: ارتفاع 78، padding 36 (كل شيء × 1.5)
- ديسكتوب: ارتفاع 104، padding 48 (كل شيء × 2)
- **الشكل واحد على كل الأجهزة!** ✅

---

## 🔍 Grid Layouts

### قاعدة مهمة:

عدد الأعمدة ممكن يختلف، لكن **النسب جوا كل كارت ثابتة**:

```dart
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: context.responsive.gridColumns,  // 2 → 3 → 4
    crossAxisSpacing: context.spacing.md,  // 16 → 24 → 32
    mainAxisSpacing: context.spacing.md,   // 16 → 24 → 32
    childAspectRatio: 0.9,  // ثابت لكل الأجهزة ✅
  ),
  itemBuilder: (context, index) {
    return Container(
      // النسب جوا الكونتينر ثابتة
      padding: EdgeInsets.all(context.spacing.sm),  // 12 → 18 → 24
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(context.radius.lg),  // 20 → 30 → 40
      ),
      child: Column(
        children: [
          Container(
            width: context.scale(55),   // 55 → 82.5 → 110
            height: context.scale(55),  // 55 → 82.5 → 110
            // النسبة 1:1 ثابتة ✅
          ),
          SizedBox(height: context.spacing.xs),  // 8 → 12 → 16
          Text('المادة', style: context.textStyles.caption),
        ],
      ),
    );
  },
)
```

---

## ✅ Checklist للمطورين

عند كتابة أي UI جديد، تأكد:

- [ ] كل `width` و `height` يستخدم `context.scale()`
- [ ] كل `fontSize` يستخدم `context.sp()` أو `context.textStyles`
- [ ] كل `padding` و `margin` يستخدم `context.spacing` أو `context.scale()`
- [ ] كل `Icon size` يستخدم `context.iconSize` أو `context.sp()`
- [ ] كل `borderRadius` يستخدم `context.radius` أو `context.scale()`
- [ ] النسب بين width و height ثابتة (مثلاً 1:2 على كل الأجهزة)
- [ ] لا يوجد أي رقم ثابت في الكود
- [ ] تم الاختبار على device_preview (موبايل، تابلت، ديسكتوب)

---

## 🧪 الاختبار

### 1. شغّل device_preview:
```bash
flutter run
```

### 2. اختبر على الأجهزة:

**iPhone 13 (Mobile):**
- ✅ كل شيء بالحجم الطبيعي
- ✅ النسب صحيحة

**iPad Pro (Tablet):**
- ✅ كل شيء أكبر بـ 1.5x
- ✅ **نفس النسب بالضبط** (هام جداً!)
- ✅ الصور واضحة ومش مقطوعة

**Desktop (Web):**
- ✅ كل شيء أكبر بـ 2x
- ✅ نفس النسب

### 3. تأكد من:

- صورة البانر: **نفس النسبة** (عرض:ارتفاع) على كل الأجهزة
- الكروت: **نفس الشكل** على كل الأجهزة
- الأزرار: **نفس النسبة** على كل الأجهزة
- النصوص: **واضحة** على كل الأجهزة
- لا يوجد **أي overflow**

---

## 📝 ملخص سريع

### الفرق بين النظام القديم والجديد:

| العنصر | القديم (Responsive) | الجديد (Uniform Scaling) |
|--------|---------------------|--------------------------|
| الفلسفة | كل عنصر له نسبة مختلفة | **كل شيء بنفس النسبة** ✅ |
| الخطوط | mobile 1x, tablet 1.6x, desktop 2x | mobile 1x, tablet **1.5x**, desktop **2x** |
| المسافات | mobile 1x, tablet 1.8x, desktop 2.2x | mobile 1x, tablet **1.5x**, desktop **2x** |
| النسب | **تختلف** بين الأجهزة ❌ | **ثابتة** على كل الأجهزة ✅ |
| الاستخدام | `sp()` للخطوط، `spacingValue()` للمسافات | **`scale()`** لكل حاجة |

### الخلاصة:
- **استخدم `context.scale()` لكل شيء**
- **النسب هتبقى ثابتة على كل الأجهزة**
- **بس الحجم بيكبر** (×1.5 للتابلت، ×2 للديسكتوب)

---

**آخر تحديث:** 17 أكتوبر 2026  
**الحالة:** Uniform Scaling System - نفس النسب على كل الأجهزة ✅
