# 📱 دليل تجربة نظام الحضور Offline

## 🎯 خطوات التجربة

### 1️⃣ تشغيل التطبيق
```bash
flutter run
```

---

### 2️⃣ تسجيل الدخول كمدرس
- افتح التطبيق
- سجل دخول بحساب مدرس
- يجب أن يكون عندك مجموعة واحدة على الأقل

---

### 3️⃣ الدخول لصفحة "حصص اليوم"
- **الطريقة:** من Bottom Navigation Bar → أول أيقونة (🏠)
- **ما يجب أن تراه:**
  - قائمة بالمجموعات المقررة اليوم
  - لو مافيش حصص: "لا توجد حصص اليوم"

---

### 4️⃣ فتح QR Scanner
- **الطريقة:** اضغط على أي مجموعة من حصص اليوم
- **ما يجب أن تراه:**
  - ✅ شاشة سوداء كاملة
  - ✅ QR Scanner في المنتصف
  - ✅ عداد في الأعلى: "تم تحضير 0 طالب محلياً"
  - ✅ زرارين في الأسفل:
    - "عرض الحضور الكامل"
    - "مزامنة الآن"

---

### 5️⃣ اختبار المسح (بدون QR حقيقي)
**ملحوظة:** لو مافيش QR للطلاب جاهز، ممكن تعمل Test بالطرق دي:

#### Option 1: Generate Test QR Code
استخدم موقع مثل [qr-code-generator.com](https://www.qr-code-generator.com/) واعمل QR code بالنص:
```
student123|محمد أحمد|12345
```

#### Option 2: Use Existing Student QR
لو عندك طلاب مسجلين، استخدم QR codes بتاعتهم

---

### 6️⃣ ما يحدث عند المسح الناجح
- ✅ **Haptic feedback:** الموبايل يهتز
- ✅ **رسالة خضراء:** "✓ محمد أحمد - تم التسجيل"
- ✅ **العداد يتحدث:** من 0 إلى 1
- ✅ **Recent list:** اسم الطالب يظهر في القائمة

---

### 7️⃣ اختبار Duplicate Prevention
- امسح نفس الـ QR مرة تانية
- **ما يجب أن تراه:**
  - ⚠️ رسالة برتقالية: "⚠️ محمد أحمد تم تسجيل حضوره مسبقاً"
  - العداد ما يتغيرش
  - مافيش تكرار في القائمة

---

### 8️⃣ عرض قائمة الحضور
- اضغط على زرار "عرض الحضور الكامل"
- **ما يجب أن تراه:**
  - ✅ Stats Header (الحاضرين، المزامن، في الانتظار)
  - ✅ قائمة بكل الطلاب الحاضرين
  - ✅ لكل طالب:
    - الرقم
    - الاسم
    - الكود
    - وقت الحضور
    - حالة المزامنة (⏱ في الانتظار)

---

### 9️⃣ اختبار Data Persistence
**هذا أهم اختبار:**

1. امسح 3-5 طلاب
2. **اقفل التطبيق تماماً** (Force close)
3. افتح التطبيق من جديد
4. ارجع لصفحة حصص اليوم
5. افتح نفس المجموعة

**ما يجب أن تراه:**
- ✅ العداد يظهر العدد الصحيح (3-5)
- ✅ Recent list فيها الطلاب
- ✅ لو دخلت "عرض الحضور" → كل الطلاب موجودين
- ✅ **مافيش data loss إطلاقاً**

---

### 🔟 اختبار المزامنة
**ملحوظة:** المزامنة للـ Firestore لسه مش مكتملة 100%، لكن الـ Button موجود

- اضغط على "مزامنة الآن"
- **ما يجب أن تراه:**
  - Loading indicator
  - رسالة: "✓ تم المزامنة بنجاح" أو "❌ فشل المزامنة"

---

## 🎯 Test Scenarios

### Scenario 1: Normal Flow
1. دخول حصص اليوم ✅
2. فتح QR Scanner ✅
3. مسح 5 طلاب ✅
4. عرض القائمة ✅
5. المزامنة ✅

### Scenario 2: Offline Test
1. **افصل النت تماماً**
2. افتح QR Scanner
3. امسح طلاب
4. **يجب أن يعمل عادي بدون أي مشاكل**

### Scenario 3: Persistence Test
1. امسح طلاب
2. اقفل التطبيق
3. افتح التطبيق
4. **البيانات موجودة**

### Scenario 4: Duplicate Test
1. امسح طالب
2. امسح نفس الطالب
3. **رسالة تحذير + مافيش تكرار**

---

## 🐛 Common Issues & Solutions

### Issue 1: QR Scanner لا يفتح
**الحل:**
- تأكد إنك ضاغط على مجموعة من تاب "حصص اليوم"
- مش من تاب "المجموعات"

### Issue 2: Camera Permission
**الحل:**
- لو طلب permission للكاميرا، اقبل
- لو رفضت، روح Settings → Permissions → Camera

### Issue 3: عداد مش متحدث
**الحل:**
- تأكد إن QR code format صحيح:
  ```
  studentId|studentName|studentCode
  ```

### Issue 4: البيانات اختفت
**الحل:**
- تأكد إنك مش عامل `flutter clean`
- البيانات محفوظة في SQLite في:
  ```
  Android: /data/data/com.example.mallawistudy/databases/
  ```

---

## 📊 Expected Performance

- **Scan response:** < 1 second
- **Save to DB:** < 100ms (instant)
- **Load list:** < 200ms
- **App restart:** Data still there ✅

---

## ✅ Success Criteria

النظام يعتبر ناجح لو:
- ✅ QR Scanner يفتح من حصص اليوم
- ✅ المسح يحفظ فوراً بدون loading
- ✅ العداد يتحدث
- ✅ Recent list تظهر
- ✅ قائمة الحضور تعرض الطلاب
- ✅ **البيانات تبقى بعد قفل التطبيق**
- ✅ Duplicate prevention يعمل
- ✅ يشتغل 100% بدون نت

---

## 🎬 Demo Video Script

لو عايز تعمل فيديو demo:

```
1. [0:00] Show teacher dashboard
2. [0:05] Navigate to "حصص اليوم"
3. [0:10] Click on a group
4. [0:15] QR Scanner opens
5. [0:20] Scan first student → Success
6. [0:25] Show counter updated
7. [0:30] Scan second student → Success
8. [0:35] Try duplicate scan → Warning
9. [0:40] Click "عرض الحضور الكامل"
10. [0:45] Show stats and list
11. [0:50] Close app completely
12. [0:55] Reopen app
13. [1:00] Show data still there
14. [1:05] Test complete! ✅
```

---

## 🚀 Ready to Test!

كل حاجة جاهزة، ابدأ التجربة الآن:

```bash
flutter run
```

**وبالتوفيق! 🎉**
