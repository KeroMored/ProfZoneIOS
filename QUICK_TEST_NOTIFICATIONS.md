# ⚡ اختبار سريع لنظام الإشعارات

## 🎯 الهدف
التأكد إن المدرس لما يبعت إشعار → يوصل للطلاب بناءً على اختياره

---

## 📋 الخطوات (5 دقائق)

### 1️⃣ رفع Cloud Functions (مرة واحدة)

```bash
cd w:\projects\mallawistudy\functions
firebase deploy --only functions
```

✅ انتظر رسالة: `Deploy complete!`

---

### 2️⃣ اختبار الطالب

#### أ. سجل دخول كطالب:
1. افتح Flutter App (Debug mode)
2. سجل دخول بأي طريقة:
   - QR Code ✅
   - Student Code ✅
   - Email/Password (لو طالب) ✅

#### ب. شوف Console:
يجب أن ترى في logs:

```
[FCM] 🔍 Finding teachers for student: xyz123
[FCM] 👥 Found 2 unique teachers
[FCM] ✅ Subscribed to all_students topic
[FCM] ✅ Subscribed to topic: teacher_abc123
[FCM] ✅ Subscribed to topic: teacher_def456
[FCM] 🎉 Successfully subscribed to all teacher topics!
```

✅ **إذا ظهر كده → الاشتراك نجح!**

---

### 3️⃣ اختبار المدرس

#### أ. سجل دخول كمدرس:
1. افتح Flutter App (في نافذة تانية أو جهاز تاني)
2. سجل دخول كمدرس

#### ب. اذهب للإشعارات:
```
الإشعارات → إرسال إشعار جديد
```

#### ج. أرسل إشعار:
1. **اختر:** "طلابي فقط" ✅
2. **اكتب:** "اختبار النظام - يرجى تجاهله"
3. **اضغط:** إرسال

---

### 4️⃣ التأكد من النتيجة

#### أ. على تطبيق الطالب:
- يجب أن يصل notification في status bar
- عند الضغط عليها → تفتح صفحة الإشعارات

#### ب. في Cloud Functions Logs:
```bash
firebase functions:log --only sendTeacherNotification --limit 5
```

يجب أن ترى:
```
🔔 New teacher notification created: notif_xyz
📢 Sending to MY STUDENTS (teacher_abc123)
✅ FCM notification sent to topic: teacher_abc123
📊 Estimated recipients: 15
```

---

## ✅ اختبارات إضافية

### Test 1: إرسال للكل
1. المدرس يختار: **"جميع المستخدمين"**
2. يكتب رسالة ويرسل
3. **النتيجة المتوقعة:** كل الطلاب يستلموا (حتى لو مش عند المدرس ده)

### Test 2: طالب عند مدرسَين
1. الطالب عند: مدرس A + مدرس B
2. مدرس A يبعت "طلابي فقط"
3. **النتيجة:** الطالب يستلم ✅
4. مدرس B يبعت "طلابي فقط"
5. **النتيجة:** الطالب يستلم ✅

### Test 3: تسجيل الخروج
1. الطالب يسجل خروج
2. **النتيجة:** يلغي الاشتراك من topics
3. Console logs:
```
[FCM] 🔍 Unsubscribing student from all topics: xyz123
[FCM] 🚫 Unsubscribed from all_students
[FCM] 🚫 Unsubscribed from teacher_abc123
[FCM] ✅ Successfully unsubscribed from all topics
```

---

## 🐛 لو مفيش إشعار وصل

### Check 1: الطالب مشترك في topics؟
```
شوف console logs عند login:
هل فيه: ✅ Subscribed to teacher_xyz ?
```

**لو لأ:**
- الطالب يسجل خروج ثم دخول
- أو: شيك `teacher_student_links` في Firestore

---

### Check 2: Cloud Function اشتغلت؟
```bash
firebase functions:log --only sendTeacherNotification
```

**لو مفيش logs:**
- يبقى Function مش اتفعلت
- شيك: هل `senderRole` في notification = `'teacher'`?

---

### Check 3: FCM token موجود؟
1. Firebase Console → Firestore
2. Collection: `fcm_tokens`
3. Document ID: {studentId}
4. **يجب يكون فيه:** `token`, `role: "student"`

**لو مش موجود:**
- الطالب يسجل خروج ثم دخول
- سيتم حفظ token تلقائياً

---

## 📊 Expected Results

| الاختبار | النتيجة المتوقعة |
|---------|-----------------|
| طالب يسجل دخول | ✅ Subscribed logs تظهر |
| مدرس يبعت "طلابي" | ✅ الطلاب بتوعه بس يستلموا |
| مدرس يبعت "الكل" | ✅ كل الطلاب يستلموا |
| طالب يسجل خروج | ✅ Unsubscribed logs تظهر |
| Cloud Function logs | ✅ مفيش errors |

---

## ⏱️ الوقت المتوقع

- **رفع Functions:** 2-3 دقائق
- **اختبار طالب:** 30 ثانية
- **اختبار مدرس:** 30 ثانية
- **شيك logs:** 30 ثانية

**المجموع:** ~5 دقائق ⚡

---

## 🎉 Success Criteria

النظام يشتغل **100%** لو:

- [x] ✅ Console logs للطالب نظيفة (subscribed messages)
- [x] ✅ الإشعار وصل للطالب
- [x] ✅ Cloud Functions logs نظيفة (مفيش errors)
- [x] ✅ Firestore notification document فيه `fcmSent: true`

---

## 🚀 Ready!

**يلا نختبر! 🎯**

الأوامر المطلوبة:
```bash
# 1. رفع Functions
cd w:\projects\mallawistudy\functions
firebase deploy --only functions

# 2. شوف logs (في نافذة منفصلة)
firebase functions:log --tail

# 3. ابدأ الاختبار!
```

---

**Date:** October 17, 2026
