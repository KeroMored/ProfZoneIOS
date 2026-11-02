# نظام امتحانات الطلاب - قيد التطوير

## ✅ ما تم إنجازه

### 1. البنية الأساسية
- ✅ إضافة تاب "الامتحانات" في Bottom Nav للطالب
- ✅ إنشاء `StudentExamsScreen` مع 3 تابات (متاحة، قادمة، مكتملة)
- ✅ إنشاء `ExamSubmissionModel` لحفظ حلول الطلاب
- ✅ تحديث `ExamsCubit` بـ `loadStudentExams()` method
- ✅ تحديث `ExamsRepository` لدعم الامتحانات للطلاب
- ✅ تحديث `ExamsRemoteDataSource` بـ `getExamsForGroups()` method

### 2. منطق العرض
- ✅ فلترة الامتحانات حسب المجموعات
- ✅ فلترة الامتحانات المتاحة (حسب الموعد والوقت)
- ✅ فلترة الامتحانات القادمة (إعلانات)
- ✅ تصميم كاردات جميلة لكل حالة

## 🔨 ما يحتاج للإكمال

### 1. صفحة حل الامتحان (`TakeExamScreen`)
**الملف المطلوب:** `lib/features/exams/presentation/screens/take_exam_screen.dart`

**المتطلبات:**
- عرض الأسئلة واحد تلو الآخر أو كلها
- عرض الصور إن وجدت
- عرض الإجابات (2-4 حسب السؤال)
- تحديد الإجابات
- عداد وقت (اختياري)
- زر "إرسال الحل"

### 2. حفظ الحلول في Firestore
**Collection جديدة:** `examSubmissions`

**Structure:**
```
examSubmissions/
  {submissionId}/
    - id: string
    - examId: string
    - studentId: string
    - studentName: string
    - answers: Map<questionId, selectedOptionIndex>
    - score: double
    - totalQuestions: int
    - submittedAt: timestamp
    - timeTakenSeconds: int
```

### 3. تحديث الامتحانات المكتملة
- بعد إرسال الحل، الامتحان يظهر في تاب "السابقة"
- عرض النتيجة والدرجة

### 4. جلب مجموعات الطالب
**حالياً:** القائمة فارغة `_studentGroupIds = []`

**المطلوب:**
- إضافة `groups` field في `UserModel` للطالب
- أو query من Firestore للمجموعات التي يتبعها الطالب

### 5. Route للامتحان
**إضافة في:** `lib/config/routes/app_router.dart`

```dart
GoRoute(
  path: '/take-exam',
  name: 'takeExam',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>;
    final exam = extra['exam'] as ExamModel;
    final studentId = extra['studentId'] as String;
    
    return TakeExamScreen(
      exam: exam,
      studentId: studentId,
    );
  },
),
```

### 6. صفحة نتيجة الامتحان (اختيارية)
بعد الإرسال، عرض:
- الدرجة
- عدد الإجابات الصحيحة/الخاطئة
- الوقت المستغرق
- خيار مراجعة الإجابات (اختياري)

## 📋 الأولويات

### Priority 1 (عالي)
1. ✅ إنشاء `TakeExamScreen`
2. ✅ حساب الدرجة وحفظ الحل
3. ✅ عرض الامتحانات المكتملة مع النتيجة

### Priority 2 (متوسط)
4. جلب مجموعات الطالب بشكل صحيح
5. منع الطالب من حل نفس الامتحان مرتين
6. عرض رسالة إذا لم يكن في أي مجموعة

### Priority 3 (منخفض)
7. صفحة نتائج مفصلة
8. إحصائيات للطالب
9. Notification عند نزول امتحان جديد

## 🎯 الخطوة التالية

**ابدأ بإنشاء `TakeExamScreen`:**

1. صفحة تعرض الأسئلة
2. اختيار الإجابات
3. حساب الدرجة
4. حفظ في Firestore
5. إرجاع إلى قائمة الامتحانات

بعد ذلك نكمل الباقي!
