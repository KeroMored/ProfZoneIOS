# 🔑 بيانات الاختبار - Test Credentials

## للاختبار المحلي والـ Google Play Console

### 👨‍🏫 تسجيل الدخول كمدرس (Teacher Login)

```
Email: test.teacher@profzone.com
Password: Test123456
```

**ملاحظة مهمة:**
- يجب إنشاء هذا الحساب أولاً في Firebase Console أو من Admin Panel
- يجب أن يكون المدرس موجود في `teachers` collection في Firestore
- يجب تفعيل Email/Password Authentication في Firebase Console

---

### 👨‍💼 تسجيل الدخول كـ Admin

```
Email: kerolesmored@gmail.com
Password: (كلمة المرور الخاصة بك)
```

---

### 👨‍🎓 تسجيل الدخول كطالب (Student Login)

**الطريقة الأولى: كود الطالب**
```
أدخل أي رقم للاختبار (مثل: 12345)
```

**الطريقة الثانية: QR Code**
```
1. سجل دخول كمدرس
2. اذهب لصفحة المجموعات
3. ادخل على أي مجموعة
4. اضغط على أي طالب
5. امسح الـ QR Code من صفحة تفاصيل الطالب
```

---

### 🌐 تسجيل الدخول كضيف (Guest)

```
اضغط على "تسجيل الدخول كضيف"
لا يتطلب أي بيانات
```

---

## 📝 ملاحظات للـ Google Play Testing

عند رفع التطبيق على Google Play، استخدم هذا النص في **Testing instructions**:

```
Test Instructions / تعليمات الاختبار
==========================================

Teacher Login:
Email: test.teacher@profzone.com
Password: Test123456

Student Login:
Enter any student code (example: 12345)

Guest Login:
Click "Login as Guest" button

Note: The app does not require account creation for testing.
All features are accessible using the credentials above.
```

---

## ✅ Checklist قبل الرفع على Google Play

- [ ] تفعيل Email/Password في Firebase Console
- [ ] إنشاء حساب test.teacher@profzone.com في Firebase Auth
- [ ] إضافة المدرس في teachers collection في Firestore
- [ ] اختبار تسجيل الدخول بجميع الطرق
- [ ] التأكد من Firebase Rules صحيحة
- [ ] اختبار التطبيق على جهاز حقيقي
- [ ] تجربة الـ APK النهائي قبل الرفع

---

## 🔧 خطوات إنشاء حساب الاختبار

### في Firebase Console:

1. افتح Authentication → Users
2. اضغط "Add user"
3. أدخل:
   - Email: test.teacher@profzone.com
   - Password: Test123456
4. اضغط "Add user"

### في Firestore (teachers collection):

```json
{
  "userId": "[UID من Firebase Auth]",
  "email": "test.teacher@profzone.com",
  "name": "Test Teacher",
  "phoneNumber": "01000000000",
  "subject": "رياضيات",
  "bio": "مدرس اختبار",
  "isActive": true,
  "createdAt": [Timestamp],
  "updatedAt": [Timestamp]
}
```

أو أسهل: استخدم Admin Panel في التطبيق لإضافة المدرس!

---

تم! 🎉
