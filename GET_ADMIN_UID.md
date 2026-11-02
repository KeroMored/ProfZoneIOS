# كيف تحصل على UID الأدمن

## الطريقة 1: من Firebase Console (الأسهل)

### الخطوات:
1. افتح Firebase Console: https://console.firebase.google.com/
2. اختر مشروع "profzone"
3. من القائمة اليسرى، اضغط على **Authentication**
4. اضغط على تبويب **Users**
5. ابحث عن الإيميل: **kerolesmored@gmail.com**
6. في نفس الصف، ستجد عمود **User UID**
7. انسخ UID (سيكون على شكل: `abc123xyz456def789...`)

### مثال:
```
Email: kerolesmored@gmail.com
User UID: KjH89GfD34sAq12RtY67uVwX45zN
```

---

## الطريقة 2: من كود التطبيق

### إذا كنت تريد طباعة UID في Console:

1. سجل دخول بحساب kerolesmored@gmail.com في التطبيق
2. افتح Android Studio / VS Code
3. انظر إلى Console/Logcat
4. ابحث عن رسالة تحتوي على UID

### أو أضف هذا الكود مؤقتاً:

في ملف `lib/features/auth/data/repositories/auth_repository_impl.dart`:

```dart
// في دالة signInWithGoogle، أضف بعد تسجيل الدخول:
print('🔑 Current User UID: ${firebaseUser.uid}');
print('📧 Current User Email: ${firebaseUser.email}');
```

ثم:
1. سجل دخول بحساب الأدمن
2. انسخ UID من Console
3. احذف الكود المؤقت

---

## الطريقة 3: استخدام Firebase CLI (متقدم)

إذا كان لديك Firebase CLI مثبت:

```bash
firebase auth:export users.json --project your-project-id
```

ثم افتح ملف `users.json` وابحث عن kerolesmored@gmail.com

---

## بعد الحصول على UID:

### 1. افتح ملف `FINAL_RULES.txt`

### 2. ابحث عن السطر:
```javascript
function isAdmin() {
  return isAuthenticated() && request.auth.uid == 'YOUR_ADMIN_UID_HERE';
}
```

### 3. استبدل `YOUR_ADMIN_UID_HERE` بـ UID الحقيقي:
```javascript
function isAdmin() {
  return isAuthenticated() && request.auth.uid == 'KjH89GfD34sAq12RtY67uVwX45zN';
}
```

### 4. انسخ كل محتوى FINAL_RULES.txt

### 5. الصقه في Firebase Console:
- Firestore Database > Rules > Publish

---

## ملاحظات مهمة:

✅ **UID فريد ولا يتغير**
- كل مستخدم له UID واحد فقط
- لا يتغير أبداً حتى لو غير الإيميل أو كلمة المرور

⚠️ **لا تخلط بين UID والإيميل**
- UID: `KjH89GfD34sAq12RtY67uVwX45zN` (حروف وأرقام عشوائية)
- Email: `kerolesmored@gmail.com`

🔒 **احتفظ بـ UID في مكان آمن**
- لن تحتاج لتغييره مرة أخرى
- يمكنك وضعه في ملف خاص أو في تعليق في الكود

---

## أمثلة على UID صحيح:

✅ صحيح:
```
abc123XYZ456def789GHI012jkl345
KjH89GfD34sAq12RtY67uVwX45zN
9vL2mP8nQ4rS6tU1wX3yZ5aB7cD0
```

❌ خطأ (ليس UID):
```
kerolesmored@gmail.com
YOUR_ADMIN_UID_HERE
admin123
```

---

## هل تحتاج مساعدة؟

إذا لم تستطع إيجاد UID:
1. تأكد أنك سجلت دخول بحساب kerolesmored@gmail.com مرة واحدة على الأقل
2. تأكد أنك في المشروع الصحيح في Firebase Console
3. تأكد من قسم Authentication > Users
