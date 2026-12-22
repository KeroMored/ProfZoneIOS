# 🧪 Testing Plan للـ Firestore Rules الجديدة

## ⚡ Quick Start

**قبل ما تعمل deploy:**
1. ✅ Backup الـ rules القديمة
2. ✅ Deploy الـ rules الجديدة
3. ✅ Test كل سيناريو تحت
4. ⚠️ إذا حصل مشكلة → Rollback فوراً

---

## 📋 Testing Checklist

### 1️⃣ Student QR Login ✅

**الهدف:** التأكد إن QR Login لسه شغال

#### Test Steps:
1. افتح الـ app كـ guest
2. اضغط على "تسجيل دخول بالـ QR"
3. امسح QR code لطالب (مثال: studentCode = "100072")
4. **Expected Result:**
   - ✅ Login ينجح
   - ✅ Dashboard يفتح
   - ✅ بيانات الطالب تظهر

#### If Failed:
- Check Firebase Console → Firestore → Rules tab
- Look for: "permission denied" على `students` collection
- **Most likely issue:** `allow get: if true` مش شغال

---

### 2️⃣ Student Data Access ✅

**الهدف:** التأكد إن الطالب يقدر يقرأ بياناته فقط

#### Test Steps:
1. سجل دخول كـ طالب (studentCode = "100072")
2. افتح Dashboard
3. جرب تشوف:
   - ✅ Homeworks (الخاصة بيك)
   - ✅ Attendance records (الخاصة بيك)
   - ✅ Notifications (الخاصة بيك)
   - ✅ Exams (الخاصة بيك)

#### Expected Results:
- ✅ كل البيانات الخاصة بالطالب تظهر
- ✅ Dashboard يشتغل بدون errors

#### If Failed:
- Check console logs للـ "permission denied"
- **Most likely issue:** `isStudentOwner()` function مش شغالة صح

---

### 3️⃣ Student Cross-Access Test ❌

**الهدف:** التأكد إن الطالب **لا يقدر** يقرأ بيانات طالب تاني

#### Manual Test (Optional):
استخدم Firebase Console:
1. افتح Firestore
2. جرب تعمل query على `homework_submissions` collection
3. Filter: `studentId == "<another_student_id>"`
4. **Expected Result:** ❌ Permission Denied (if not admin)

#### Automatic Test:
الـ app مش المفروض يحاول يقرأ بيانات طلاب تانيين.
- إذا ظهر "permission denied" error → **هذا عادي وصحيح ✅**
- إذا مفيش errors → **كل حاجة شغالة ✅**

---

### 4️⃣ Teacher Login ✅

**الهدف:** التأكد إن المدرس يقدر يسجل دخول

#### Test Steps:
1. افتح الـ app
2. اضغط على "تسجيل دخول المدرس"
3. ادخل email + password
4. **Expected Result:**
   - ✅ Login ينجح
   - ✅ Teacher Dashboard يفتح
   - ✅ قائمة الطلاب تظهر

#### If Failed:
- Check if email موجود في `teachers` collection
- Check Firebase Auth
- **Most likely issue:** Whitelist check فشل

---

### 5️⃣ Teacher Data Access ✅

**الهدف:** التأكد إن المدرس يقدر يقرأ بيانات طلابه فقط

#### Test Steps:
1. سجل دخول كـ مدرس (teacherId = "abc123")
2. افتح قائمة الطلاب
3. اختار طالب
4. جرب تشوف:
   - ✅ Student profile
   - ✅ Attendance records
   - ✅ Homework submissions
   - ✅ Exam submissions

#### Expected Results:
- ✅ كل بيانات طلاب المدرس تظهر
- ✅ Dashboard يشتغل بدون errors

#### If Failed:
- Check console logs
- **Most likely issue:** `resource.data.teacherId == request.auth.uid` check فشل

---

### 6️⃣ Teacher Cross-Access Test ❌

**الهدف:** التأكد إن المدرس A **لا يقدر** يقرأ بيانات طلاب المدرس B

#### Manual Test:
1. سجل دخول كـ Teacher A
2. جرب تفتح group أو student بتاع Teacher B (via URL manipulation)
3. **Expected Result:** ❌ Permission Denied أو empty data

#### Automatic Test:
الـ app مش المفروض يعرض طلاب مدرسين تانيين.
- إذا Teacher A شاف طلاب بس الخاصين بيه → ✅ Success
- إذا Teacher A شاف طلاب مدرسين تانيين → ❌ Security Issue!

---

### 7️⃣ Teacher Send Notification ✅

**الهدف:** التأكد إن المدرس يقدر يبعت notifications

#### Test Steps:
1. سجل دخول كـ مدرس
2. اضغط على "إرسال إشعار"
3. اختار group/students
4. ابعت notification
5. **Expected Result:**
   - ✅ Notification يتبعت
   - ✅ Cloud Function تشتغل
   - ✅ الطلاب يستلموا الإشعار

#### If Failed:
- Check `notifications` collection rules
- **Most likely issue:** `allow create: if isTeacher()` مش شغال

---

### 8️⃣ Student Receive Notification ✅

**الهدف:** التأكد إن الطالب يقدر يستلم ويقرأ notifications

#### Test Steps:
1. المدرس يبعت notification لطالب
2. الطالب يفتح الـ app
3. اضغط على notification bell
4. **Expected Result:**
   - ✅ Notifications تظهر
   - ✅ الطالب يقدر يفتح notification
   - ✅ الطالب يقدر يعمل "mark as read"

#### If Failed:
- Check `user_notifications/{userId}/notifications` rules
- **Most likely issue:** `ownsDocument(userId)` مش شغال

---

### 9️⃣ Student Submit Homework ✅

**الهدف:** التأكد إن الطالب يقدر يسلم homework

#### Test Steps:
1. المدرس يعمل homework جديد
2. الطالب يفتح الـ homework
3. الطالب يملأ الإجابات
4. الطالب يضغط "تسليم"
5. **Expected Result:**
   - ✅ Homework submission تتعمل
   - ✅ المدرس يشوف الـ submission

#### If Failed:
- Check `homework_submissions` collection rules
- **Most likely issue:** `allow create: if isStudentOwner()` مش شغال

---

### 🔟 Admin Full Access ✅

**الهدف:** التأكد إن الأدمن يقدر يوصل لكل حاجة

#### Test Steps:
1. سجل دخول كـ Admin
2. جرب تفتح:
   - ✅ All students
   - ✅ All teachers
   - ✅ All groups
   - ✅ All notifications
   - ✅ All submissions

#### Expected Results:
- ✅ الأدمن يشوف **كل حاجة**
- ✅ لا توجد permission denied errors

#### If Failed:
- Check `isAdmin()` function
- Check if admin email موجود في الـ admin list
- **Most likely issue:** `isAdmin()` check فشل

---

## 🚨 Common Issues & Solutions

### Issue 1: "Permission Denied" على QR Login

**السبب:**
- `allow get: if true` مش موجود على `students` أو `device_bindings`

**الحل:**
```javascript
match /students/{studentId} {
  allow get: if true;  // ✅ Must be "get" not "read"
}
```

---

### Issue 2: Student مش قادر يشوف بياناته

**السبب:**
- `ownsDocument()` function مش شغالة
- `currentAuthUid` mapping مش موجود

**الحل:**
1. Check user document في Firestore
2. Verify `currentAuthUid` field موجود
3. Verify `currentAuthUid == request.auth.uid`

---

### Issue 3: Teacher مش قادر يشوف طلابه

**السبب:**
- `resource.data.teacherId == request.auth.uid` check فشل
- Teacher UID مش matching

**الحل:**
1. Check `teacher_student_links` documents
2. Verify `teacherId` field = Firebase Auth UID للمدرس
3. Check Firebase Console → Authentication → Users

---

### Issue 4: Notifications مش بتظهر للطالب

**السبب:**
- `ownsDocument(userId)` function مش شغالة على `user_notifications`

**الحل:**
1. Check notification document path
2. Path should be: `user_notifications/{studentCode}/notifications/{notifId}`
3. NOT: `user_notifications/{firebase_uid}/notifications/{notifId}`

---

### Issue 5: Rules evaluation slow

**السبب:**
- كثرة استخدام `get()` و `exists()` في الـ rules

**الحل (Future Optimization):**
- استخدام Custom Claims بدلاً من `get()`
- Cloud Function تضيف `studentCode` كـ custom claim عند login

---

## 📊 Performance Metrics

### Before (Old Rules):
- **Security Score:** ⚠️ Low (public read على 4 collections)
- **Rules Evaluation:** Fast (no complex checks)
- **Document Reads (from rules):** 0

### After (New Rules):
- **Security Score:** ✅ High (ownership validation على كل collections)
- **Rules Evaluation:** Medium (استخدام `get()` و `exists()`)
- **Document Reads (from rules):** ~1-2 per operation

**Cost Impact:**
- إضافة ~1-2 document reads per operation (للـ ownership check)
- مثال: قراءة notification → 1 read (notification) + 1 read (user document check) = **2 reads total**
- **هذا مقبول** مقارنة بالأمان اللي بنحصل عليه

---

## ✅ Success Criteria

### كل الـ tests تعدي:
- ✅ Student QR Login works
- ✅ Student can read own data
- ✅ Student CANNOT read other students' data
- ✅ Teacher can login
- ✅ Teacher can read their students' data
- ✅ Teacher CANNOT read other teachers' data
- ✅ Teacher can send notifications
- ✅ Student can receive notifications
- ✅ Student can submit homework/exams
- ✅ Admin has full access

### No breaking changes:
- ✅ Dashboard يفتح بدون errors
- ✅ Notifications تشتغل
- ✅ Homework submission تشتغل
- ✅ Attendance يشتغل
- ✅ Payments يشتغل

---

## 🔄 Rollback Plan

### إذا حصل أي مشكلة:

#### Step 1: Check Firebase Console
```
Firebase Console → Firestore → Rules → Look for errors
```

#### Step 2: Check App Logs
```
Look for "permission denied" errors in console
Note which collection and operation failed
```

#### Step 3: Quick Fix (If Possible)
```
Edit firestore.rules
Fix the specific rule
Deploy again: firebase deploy --only firestore:rules
```

#### Step 4: Rollback (If Can't Fix Quickly)
```bash
# Use backup rules
cp firestore.rules.backup firestore.rules

# Deploy old rules
firebase deploy --only firestore:rules

# Notify team
echo "Rules rolled back to previous version"
```

---

## 📞 Support Checklist

إذا حصل مشكلة، اجمع المعلومات دي:

1. **Which user role?** (Student / Teacher / Admin)
2. **Which operation?** (Read / Write / Delete)
3. **Which collection?** (students / notifications / etc.)
4. **Error message?** (copy full error from console)
5. **Document ID?** (if applicable)
6. **User ID?** (Firebase Auth UID or studentCode)

---

## 🎯 Final Notes

### ما تقلقش من:
- ✅ Permission denied errors **أثناء development** (هذا عادي)
- ✅ Rules evaluation time (acceptable overhead للأمان)
- ✅ Document reads من rules (cost مقبول)

### اقلق من:
- ❌ Permission denied للـ users العاديين في production
- ❌ Dashboard مش بيفتح
- ❌ Login مش شغال
- ❌ Notifications مش بتوصل

---

**🎉 لو كل الـ tests عدت، يبقى الـ rules شغالة 100%! 🎉**

**📝 اكتب ملاحظاتك هنا بعد الـ testing:**

- [ ] Student QR Login: ✅ / ❌
- [ ] Student Data Access: ✅ / ❌
- [ ] Teacher Login: ✅ / ❌
- [ ] Teacher Data Access: ✅ / ❌
- [ ] Notifications: ✅ / ❌
- [ ] Homework Submission: ✅ / ❌
- [ ] Admin Access: ✅ / ❌

**Problems Found:**
```
<write any problems here>
```

**Solutions Applied:**
```
<write solutions here>
```
