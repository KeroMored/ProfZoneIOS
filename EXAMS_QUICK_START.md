# 🚀 نظام الامتحانات - دليل البدء السريع

## ⚡ البدء في 5 دقائق

---

## 1️⃣ تحقق من التثبيت ✅

```bash
# تأكد من عدم وجود أخطاء
flutter analyze

# إذا كل شيء تمام، run
flutter run
```

**المتوقع**: التطبيق يعمل بدون أخطاء compilation.

---

## 2️⃣ إضافة Firestore Rules 🔒

### افتح Firebase Console
1. اذهب إلى: https://console.firebase.google.com/
2. اختر مشروعك: **ProfZone**
3. من القائمة الجانبية: **Firestore Database**
4. اضغط **Rules**

### أضف القواعد
انسخ المحتوى من ملف `FIRESTORE_RULES_EXAMS.txt` والصقه في قسم Rules.

**Important**: احتفظ بالـ rules الموجودة (للطلاب، المدرسين، المجموعات، إلخ) وأضف فقط قسم الامتحانات.

```javascript
// أضف هذا القسم قبل الإغلاق الأخير }

    // Exams Collection Rules
    match /exams/{examId} {
      allow read: if isAuthenticated() && (
        resource.data.teacherId == request.auth.uid ||
        isStudentInTargetGroups(resource.data.targetGroupIds)
      );
      
      allow create: if isAuthenticated() && 
        isTeacher() &&
        request.resource.data.teacherId == request.auth.uid;
      
      allow update: if isAuthenticated() && 
        isTeacher() &&
        resource.data.teacherId == request.auth.uid;
      
      allow delete: if isAuthenticated() && 
        isTeacher() &&
        resource.data.teacherId == request.auth.uid;
    }

    // Exam Submissions Collection Rules
    match /exam_submissions/{submissionId} {
      allow read: if isAuthenticated() && (
        resource.data.studentId == request.auth.uid ||
        isTeacherOfExam(resource.data.examId)
      );
      
      allow create: if isAuthenticated() && 
        isStudent() &&
        request.resource.data.studentId == request.auth.uid;
      
      allow update: if false;
      
      allow delete: if isAuthenticated() && 
        isTeacher() &&
        isTeacherOfExam(resource.data.examId);
    }
```

### اضغط **Publish**

---

## 3️⃣ اختبار سريع 🧪

### A. تسجيل الدخول كمدرس
1. افتح التطبيق
2. سجل دخول بحساب مدرس
3. يجب أن تصل لـ Teacher Dashboard

### B. افتح قائمة الامتحانات
1. في Teacher Dashboard
2. scroll للأسفل لقسم "المزيد"
3. اضغط زر **"الامتحانات"** (الأيقونة: 📝)
4. يجب أن تفتح شاشة بها 3 تبويبات

✅ **إذا فتحت الشاشة = النظام يعمل!**

### C. أنشئ امتحان تجريبي
1. اضغط الـ FloatingActionButton البرتقالي (+)
2. املأ البيانات:
   - **الاسم**: "امتحان تجريبي"
   - **المجموعات**: اختر أي مجموعة
3. اضغط **"+ إضافة سؤال"**
4. املأ السؤال:
   - **السؤال**: "كم 2 + 2؟"
   - **الخيارات**: 3، 4 ✓، 5، 6
5. اضغط **"إضافة السؤال"**
6. اضغط **"حفظ ونشر"**

✅ **إذا ظهر الامتحان في القائمة = كل شيء تمام!**

---

## 4️⃣ الميزات الأساسية 📋

### إنشاء امتحان
```
Teacher Dashboard 
  → "الامتحانات" 
    → FAB (+) 
      → املأ البيانات 
        → أضف أسئلة 
          → "حفظ ونشر"
```

### حفظ كمسودة
```
أثناء الإنشاء 
  → اضغط "حفظ كمسودة"
    → يحفظ محلياً في الجهاز
```

### نشر مسودة
```
قائمة الامتحانات 
  → تبويب "المسودات" 
    → ⋮ على المسودة 
      → "نشر"
```

### حذف امتحان
```
قائمة الامتحانات 
  → ⋮ على الامتحان 
    → "حذف" 
      → تأكيد
```

### أرشفة امتحان
```
تبويب "المنشورة" 
  → ⋮ على الامتحان 
    → "أرشفة"
```

---

## 5️⃣ نصائح سريعة 💡

### ✅ DO (افعل)
- احفظ الامتحان كمسودة أثناء العمل
- اختبر الامتحان قبل نشره للطلاب
- استخدم أسماء واضحة للامتحانات
- راجع الأسئلة والإجابات قبل النشر

### ❌ DON'T (لا تفعل)
- لا تنشر امتحان بدون مراجعة
- لا تنس اختيار المجموعات المستهدفة
- لا تضف أسئلة بدون تحديد الإجابة الصحيحة
- لا تحاول النشر بدون إنترنت

---

## 6️⃣ استكشاف الأخطاء 🔧

### المشكلة: "لا يوجد اتصال بالإنترنت"
**الحل**:
- تحقق من اتصال الإنترنت
- إذا كنت تريد الحفظ فقط، استخدم "حفظ كمسودة"

### المشكلة: زر "الامتحانات" غير موجود
**الحل**:
- تأكد أنك مسجل دخول كمدرس (ليس طالب)
- تأكد أنك في Teacher Dashboard

### المشكلة: "Permission denied" في Firestore
**الحل**:
- تأكد من إضافة Firestore Rules (الخطوة 2)
- تحقق من أن Rules منشورة (Published)

### المشكلة: التطبيق يتعطل عند فتح الامتحانات
**الحل**:
1. افتح Terminal
2. قم بتشغيل: `flutter clean`
3. ثم: `flutter pub get`
4. ثم: `flutter run`

### المشكلة: الأيقونات لا تظهر
**الحل**:
- تحقق من اتصال الإنترنت (أول مرة تحتاج تحميل fonts)
- أعد تشغيل التطبيق

---

## 7️⃣ الدعم والمساعدة 📞

### للمشاكل التقنية:
1. اقرأ `EXAMS_TESTING_GUIDE.md` للاختبارات التفصيلية
2. راجع `EXAMS_SYSTEM_INTEGRATION_COMPLETE.md` للتوثيق الكامل
3. تحقق من logs في console

### لإضافة ميزات جديدة:
- راجع `EXAMS_SYSTEM_ARCHITECTURE.md` لفهم البنية

---

## ✅ Checklist البدء السريع

- [ ] التطبيق يعمل بدون أخطاء (`flutter run`)
- [ ] Firestore Rules مضافة ومنشورة
- [ ] يمكن الوصول لشاشة الامتحانات
- [ ] يمكن إنشاء امتحان تجريبي
- [ ] الامتحان التجريبي يظهر في القائمة
- [ ] يمكن حذف الامتحان التجريبي

**إذا كل ✅ تمام = أنت جاهز للاستخدام! 🎉**

---

## 📱 الخطوات التالية

بعد التأكد من أن كل شيء يعمل:

1. **للمدرس**:
   - أنشئ امتحاناتك الحقيقية
   - راجع الأسئلة بعناية
   - حدد المجموعات المستهدفة بدقة
   - اختبر الجدولة إذا كنت تستخدمها

2. **للتطوير المستقبلي**:
   - [ ] EditExamScreen (تعديل الامتحانات)
   - [ ] ExamDetailScreen (تفاصيل وإحصائيات)
   - [ ] جزء الطالب (حل الامتحانات)

---

**آخر تحديث**: 13 أغسطس 2026  
**الإصدار**: 1.0.0  
**الحالة**: ✅ جاهز للاستخدام
