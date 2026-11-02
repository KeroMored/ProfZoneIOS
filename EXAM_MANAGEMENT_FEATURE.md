# ميزة إدارة الامتحانات - Exam Management Feature

## نظرة عامة / Overview

تم تطوير نظام متكامل لإدارة الامتحانات مع التحميل التدريجي (lazy loading)، والترقيم (pagination)، وإمكانية إضافة وتعديل الامتحانات والأسئلة.

## الميزات المضافة / Added Features

### 1. التحميل التدريجي والترقيم (Lazy Loading & Pagination)

**صفحة قائمة الامتحانات** - `exams_list_screen.dart`
- ✅ تحميل 10 امتحانات في كل صفحة
- ✅ كل تاب بار (Draft, Published, Archived) يحمل بياناته بشكل مستقل
- ✅ استخدام `AutomaticKeepAliveClientMixin` للحفاظ على حالة التابات
- ✅ `ScrollController` للتحميل التلقائي عند الوصول لنهاية القائمة
- ✅ زر Refresh (FAB) لكل تاب لإعادة التحميل يدوياً
- ✅ حالة فارغة (Empty State) مع رسالة واضحة
- ✅ مؤشر تحميل (Loading Indicator) أسفل القائمة

**الاستعلام من Firestore:**
```dart
final query = FirebaseFirestore.instance
    .collection('exams')
    .where('teacherId', isEqualTo: teacherId)
    .where('status', isEqualTo: status.name)
    .orderBy('createdAt', descending: true)
    .limit(10);

// للصفحة التالية:
query.startAfterDocument(_lastDocument)
```

### 2. صفحة تفاصيل الامتحان (Exam Detail Screen)

**الملف:** `exam_detail_screen.dart`

**المحتويات:**
- ✅ عرض معلومات الامتحان الأساسية (العنوان، الحالة، عدد الأسئلة، المجموعات)
- ✅ عرض المواعيد المحددة إذا كانت موجودة
- ✅ قائمة الأسئلة مع خياراتها
- ✅ تمييز الإجابة الصحيحة بلون أخضر
- ✅ أزرار تعديل/حذف لكل سؤال
- ✅ زر تعديل معلومات الامتحان في AppBar
- ✅ زر حذف الامتحان في AppBar
- ✅ FAB لإضافة سؤال جديد
- ✅ Pull-to-refresh لإعادة التحميل

**الانتقال إلى صفحة التفاصيل:**
```dart
// من قائمة الامتحانات
ExamCard(
  exam: exam,
  onTap: () => context.push('/exam-detail', extra: exam),
  ...
)
```

### 3. شاشة إضافة/تعديل السؤال (Add/Edit Question Screen)

**الملف:** `add_edit_question_screen.dart`

**الميزات:**
- ✅ شاشة موحدة للإضافة والتعديل
- ✅ عنوان ديناميكي (إضافة/تعديل) حسب الحالة
- ✅ حقل نص السؤال (إجباري)
- ✅ حقل رابط صورة السؤال (اختياري)
- ✅ معاينة الصورة إذا كان الرابط صحيح
- ✅ اختيار عدد الخيارات (2-4 خيارات)
- ✅ زر أخضر لتحديد الإجابة الصحيحة
- ✅ التحقق من عدم تكرار الخيارات
- ✅ تمييز بصري للإجابة الصحيحة

**الاستخدام:**
```dart
// إضافة سؤال جديد
final question = await context.push<ExamQuestionModel>(
  '/add-edit-question',
  extra: {
    'questionNumber': questionNumber,
    'existingQuestion': null,
  },
);

// تعديل سؤال موجود
final question = await context.push<ExamQuestionModel>(
  '/add-edit-question',
  extra: {
    'questionNumber': questionNumber,
    'existingQuestion': existingQuestion,
  },
);
```

### 4. شاشة تعديل معلومات الامتحان (Edit Exam Info Screen)

**الملف:** `edit_exam_info_screen.dart`

**الميزات:**
- ✅ تعديل اسم الامتحان
- ✅ تفعيل/إلغاء تفعيل المواعيد المحددة
- ✅ اختيار تاريخ الامتحان
- ✅ اختيار وقت البداية والنهاية
- ✅ اختيار المجموعات المستهدفة
- ✅ أزرار "اختيار الكل" و "إلغاء الكل" للمجموعات
- ✅ التحقق من صحة البيانات
- ✅ التحقق من أن وقت النهاية بعد وقت البداية

**الاستخدام:**
```dart
final result = await context.push<bool>(
  '/edit-exam-info',
  extra: exam,
);

if (result == true) {
  // تم التحديث بنجاح، إعادة تحميل البيانات
  _loadExamDetails();
}
```

## تحديثات ExamsCubit

تم التأكد من وجود دالة `updateExam()` في ExamsCubit:

```dart
Future<void> updateExam(ExamModel exam) async {
  emit(ExamUpdating());

  final updatedExam = exam.copyWith(updatedAt: DateTime.now());
  final result = await repository.updateExam(updatedExam);

  result.fold(
    (failure) => emit(ExamsError(failure.message)),
    (_) => emit(ExamUpdated()),
  );
}
```

## المسارات المضافة (Routes)

تم إضافة المسارات التالية في `app_router.dart`:

```dart
// شاشة إضافة/تعديل السؤال
GoRoute(
  path: '/add-edit-question',
  name: 'addEditQuestion',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>;
    return AddEditQuestionScreen(
      questionNumber: extra['questionNumber'] as int,
      existingQuestion: extra['existingQuestion'] as ExamQuestionModel?,
    );
  },
),

// شاشة تعديل معلومات الامتحان
GoRoute(
  path: '/edit-exam-info',
  name: 'editExamInfo',
  builder: (context, state) {
    final exam = state.extra as ExamModel;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => getIt<ExamsCubit>()),
        BlocProvider(create: (context) => getIt<GroupsCubit>()),
      ],
      child: EditExamInfoScreen(exam: exam),
    );
  },
),

// صفحة تفاصيل الامتحان
GoRoute(
  path: '/exam-detail',
  name: 'examDetail',
  builder: (context, state) {
    final exam = state.extra as ExamModel;
    return BlocProvider(
      create: (context) => getIt<ExamsCubit>(),
      child: ExamDetailScreen(exam: exam),
    );
  },
),
```

## Firebase Indexes

تم إضافة Index جديد في `firestore.indexes.json`:

```json
{
  "collectionGroup": "exams",
  "queryScope": "COLLECTION",
  "fields": [
    {"fieldPath": "teacherId", "order": "ASCENDING"},
    {"fieldPath": "status", "order": "ASCENDING"},
    {"fieldPath": "createdAt", "order": "DESCENDING"}
  ]
}
```

**لتطبيق الـ Indexes:**
```bash
firebase deploy --only firestore:indexes
```

## تحديثات على الملفات الموجودة

### create_exam_screen.dart
- ✅ تحديث استدعاء شاشة إضافة/تعديل السؤال من `/add-question` إلى `/add-edit-question`

### exams_list_screen.dart
- ✅ تنفيذ دالة `_navigateToExamDetail()` للانتقال إلى صفحة التفاصيل

## بنية البيانات (Data Structure)

### ExamQuestionModel
```dart
class ExamQuestionModel {
  final String id;
  final String questionText;
  final String? imageUrl;           // اختياري
  final List<String> options;       // 2-4 خيارات
  final int correctAnswerIndex;     // 0-3
  final int orderIndex;             // لترتيب الأسئلة
}
```

### ExamModel
```dart
class ExamModel {
  final String id;
  final String teacherId;
  final String teacherName;
  final String title;
  final List<String> targetGroupIds;
  final List<String> targetGroupNames;
  final bool hasSchedule;
  final DateTime? startTime;
  final DateTime? endTime;
  final DateTime? examDate;
  final List<ExamQuestionModel> questions;
  final ExamStatus status;          // draft, published, archived
  final int totalQuestions;
  // ... وحقول أخرى
}
```

## سير العمل (Workflow)

### 1. إنشاء امتحان جديد
```
Create Exam Screen
  ↓
Add Question(s)
  ↓
Save as Draft / Publish
  ↓
Exams List (Draft/Published Tab)
```

### 2. تعديل امتحان موجود
```
Exams List
  ↓ (اضغط على البطاقة)
Exam Detail Screen
  ↓ (أيقونة التعديل)
Edit Exam Info Screen
  ↓ (حفظ)
العودة لصفحة التفاصيل (محدثة)
```

### 3. إدارة الأسئلة
```
Exam Detail Screen
  ↓ (FAB أو زر التعديل على السؤال)
Add/Edit Question Screen
  ↓ (حفظ)
تحديث الامتحان في Firebase
  ↓
إعادة تحميل التفاصيل
```

## الحالات والأخطاء (States & Errors)

### ExamsCubit States
- `ExamsLoading` - جاري التحميل
- `ExamDetailLoaded` - تم تحميل تفاصيل الامتحان
- `ExamUpdating` - جاري التحديث
- `ExamUpdated` - تم التحديث بنجاح
- `ExamDeleting` - جاري الحذف
- `ExamDeleted` - تم الحذف بنجاح
- `ExamsError` - حدث خطأ

### معالجة الأخطاء
- ✅ رسائل خطأ واضحة بالعربية
- ✅ SnackBar لعرض حالة العملية
- ✅ تأكيد قبل الحذف
- ✅ التحقق من صحة البيانات قبل الحفظ

## الاختبار والتحقق (Testing)

### قائمة الاختبار:
- [ ] تحميل الامتحانات بالترقيم (10 لكل صفحة)
- [ ] التبديل بين التابات (Draft, Published, Archived)
- [ ] الحفاظ على حالة التاب عند التبديل
- [ ] التحميل التلقائي عند السكرول لأسفل
- [ ] زر Refresh يعمل بشكل صحيح
- [ ] فتح صفحة تفاصيل الامتحان
- [ ] إضافة سؤال جديد
- [ ] تعديل سؤال موجود
- [ ] حذف سؤال
- [ ] تعديل معلومات الامتحان
- [ ] حذف الامتحان
- [ ] معاينة صورة السؤال
- [ ] اختيار عدد الخيارات (2-4)
- [ ] تحديد الإجابة الصحيحة
- [ ] التحقق من عدم تكرار الخيارات

## الأداء (Performance)

### التحسينات المطبقة:
- ✅ Lazy Loading - تحميل 10 عناصر فقط
- ✅ Pagination - تحميل الصفحة التالية عند الحاجة
- ✅ AutomaticKeepAliveClientMixin - الحفاظ على حالة التابات
- ✅ ScrollController - كشف نهاية القائمة
- ✅ Firebase Index - تسريع الاستعلامات

## الملفات المضافة / المعدلة

### ملفات جديدة:
1. `lib/features/exams/presentation/screens/add_edit_question_screen.dart`
2. `lib/features/exams/presentation/screens/edit_exam_info_screen.dart`
3. `lib/features/exams/presentation/screens/exam_detail_screen.dart` (استبدال الملف القديم)

### ملفات معدلة:
1. `lib/config/routes/app_router.dart` - إضافة المسارات الجديدة
2. `lib/features/exams/presentation/screens/create_exam_screen.dart` - تحديث المسار
3. `lib/features/exams/presentation/screens/exams_list_screen.dart` - تنفيذ الانتقال
4. `firestore.indexes.json` - إضافة Index للامتحانات

## الخطوات التالية (Next Steps)

1. ✅ نشر Firebase Indexes:
   ```bash
   firebase deploy --only firestore:indexes
   ```

2. ⏳ اختبار شامل لجميع الوظائف
3. ⏳ اختبار الأداء مع بيانات كثيرة (100+ امتحان)
4. ⏳ اختبار على أجهزة مختلفة
5. ⏳ تحديث التوثيق إذا لزم الأمر

## ملاحظات مهمة

1. **Firebase Indexes**: تأكد من نشر Indexes قبل الاستخدام
2. **الصور**: التحقق من صحة رابط الصورة عند إضافة السؤال
3. **الترقيم**: حجم الصفحة ثابت (10) لكن يمكن تعديله من `_pageSize`
4. **الحالات الفارغة**: رسائل واضحة عند عدم وجود بيانات
5. **التحديث التلقائي**: بعد أي تعديل أو حذف، يتم إعادة تحميل البيانات

---

تم التطوير بتاريخ: أكتوبر 2026
