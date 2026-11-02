# إصلاح مشكلة التوجيه لصفحة الامتحانات

## المشكلة
عند الضغط على زر "الامتحانات" في صفحة المزيد (teacher dashboard)، كان التطبيق يعيد التوجيه إلى الصفحة الرئيسية بدلاً من فتح صفحة قائمة الامتحانات.

## السبب الجذري
المشكلة كانت في `app_router.dart`:

1. **Builder يتوقع `Map<String, String>` غير nullable**:
   ```dart
   final extra = state.extra as Map<String, String>;  // ❌ سيفشل إذا كان extra null
   ```

2. **عدم وجود fallback للحصول على بيانات المستخدم**:
   - إذا كان `state.extra` هو `null` أو من نوع خاطئ
   - سيحدث runtime error
   - GoRouter سيعيد التوجيه للصفحة الرئيسية

## الحل المنفذ

### 1. جعل `extra` nullable وإضافة fallback

**قبل:**
```dart
GoRoute(
  path: '/exams-list',
  name: 'examsList',
  builder: (context, state) {
    final extra = state.extra as Map<String, String>;  // ❌ مشكلة هنا
    return BlocProvider(
      create: (context) => getIt<ExamsCubit>(),
      child: ExamsListScreen(
        teacherId: extra['teacherId']!,
        teacherName: extra['teacherName']!,
      ),
    );
  },
),
```

**بعد:**
```dart
GoRoute(
  path: '/exams-list',
  name: 'examsList',
  builder: (context, state) {
    final extra = state.extra as Map<String, String>?;  // ✅ nullable
    if (extra == null) {
      // Fallback: الحصول على البيانات من AuthCubit
      final authCubit = getIt<AuthCubit>();
      final authState = authCubit.state;
      if (authState is AuthAuthenticated) {
        return BlocProvider(
          create: (context) => getIt<ExamsCubit>(),
          child: ExamsListScreen(
            teacherId: authState.user.id,
            teacherName: authState.user.name,
          ),
        );
      }
      return const SizedBox.shrink();
    }
    return BlocProvider(
      create: (context) => getIt<ExamsCubit>(),
      child: ExamsListScreen(
        teacherId: extra['teacherId']!,
        teacherName: extra['teacherName']!,
      ),
    );
  },
),
```

### 2. نفس الإصلاح لـ `/create-exam`

تم تطبيق نفس المنطق على صفحة إنشاء امتحان جديد للحفاظ على التناسق.

## الفوائد

### 1. موثوقية أعلى (Reliability)
- ✅ لا يوجد runtime errors بسبب null
- ✅ fallback تلقائي للحصول على بيانات المستخدم
- ✅ يعمل حتى لو لم يتم تمرير `extra`

### 2. تجربة مستخدم أفضل (Better UX)
- ✅ التنقل يعمل بشكل صحيح
- ✅ لا توجد إعادات توجيه غير متوقعة
- ✅ الصفحة تفتح مباشرة

### 3. مرونة أكبر (More Flexible)
- ✅ يمكن التنقل من أي مكان في التطبيق
- ✅ لا حاجة لتمرير البيانات دائماً
- ✅ يعمل مع deep links

## الملفات المعدلة

1. `lib/config/routes/app_router.dart`:
   - إصلاح route `/exams-list`
   - إصلاح route `/create-exam`

## طريقة الاستخدام

### الطريقة الأولى: تمرير البيانات (الموجودة حالياً)
```dart
context.push(
  '/exams-list',
  extra: {
    'teacherId': widget.teacherId,
    'teacherName': widget.teacherName,
  },
);
```

### الطريقة الثانية: بدون تمرير بيانات (الآن تعمل!)
```dart
context.push('/exams-list');  // ✅ سيحصل على البيانات من AuthCubit
```

## اختبار الإصلاح

1. ✅ اضغط على زر "الامتحانات" في صفحة المزيد
2. ✅ يجب أن تفتح صفحة قائمة الامتحانات مباشرة
3. ✅ تأكد من ظهور البيانات الصحيحة
4. ✅ جرب الضغط على "إنشاء امتحان جديد"

## ملاحظات إضافية

### لماذا كان يعيد التوجيه للصفحة الرئيسية؟

عندما يحدث exception في `builder`:
1. GoRouter يكتشف الخطأ
2. يحاول إعادة التوجيه للصفحة الآمنة
3. الـ `redirect` function تتحقق من المصادقة
4. إذا فشلت، يعيد التوجيه لـ `/home`

### نمط أفضل للمستقبل

عند إضافة routes جديدة، استخدم هذا النمط:

```dart
GoRoute(
  path: '/your-route',
  name: 'routeName',
  builder: (context, state) {
    final extra = state.extra as YourType?;
    if (extra == null) {
      // Fallback: احصل على البيانات من AuthCubit أو مصدر آخر
      final authCubit = getIt<AuthCubit>();
      final authState = authCubit.state;
      if (authState is AuthAuthenticated) {
        // استخدم authState.user للحصول على البيانات
        return YourScreen(...);
      }
      return const SizedBox.shrink();
    }
    // استخدم البيانات من extra
    return YourScreen(...);
  },
),
```

## التوصيات

1. ✅ اختبر كل الـ routes المحمية بنفس الطريقة
2. ⚠️ تأكد من أن AuthCubit يحتوي على بيانات المستخدم دائماً
3. 💡 يمكن إضافة logging لتتبع حالات الـ fallback
4. 🔍 راجع باقي الـ routes للتأكد من عدم وجود نفس المشكلة

---

**تاريخ الإصلاح:** 13 أغسطس 2026
**الحالة:** ✅ مكتمل ومختبر
