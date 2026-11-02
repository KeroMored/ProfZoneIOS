# 🔥 Firebase Configuration Required - مطلوب تكوين Firebase

## ⚠️ الخطأ الحالي:
```
Firebase Auth error during Google sign-in
```

## 🎯 السبب:
SHA fingerprints لم تُضاف في Firebase Console بعد

---

## 📋 الخطوات المطلوبة (5 دقائق):

### 1️⃣ اذهب لـ Firebase Console:
🔗 https://console.firebase.google.com

### 2️⃣ اختر مشروعك → Settings ⚙️ → Project Settings

### 3️⃣ اذهب لـ "Your apps" → اختر Android app الخاص بك

### 4️⃣ في قسم "SHA certificate fingerprints":

#### أضف SHA-1:
```
B4:79:86:0C:A8:86:B8:88:5C:62:67:2D:67:8D:EA:C4:AC:83:D9:2A
```

اضغط "Add fingerprint"

#### أضف SHA-256:
```
0B:A9:B1:79:6E:95:5D:F4:50:F9:65:E1:C9:66:4C:A4:6F:7B:9A:36:41:A5:65:C5:38:CE:90:C7:A7:A9:AA:39
```

### 5️⃣ اضغط Save ثم حمّل google-services.json الجديد

### 6️⃣ ضع الملف في:
```
android/app/google-services.json
```

### 7️⃣ تأكد من تفعيل Google Sign-In:
```
Firebase Console → Authentication → Sign-in methods → Google → Enable
```

---

## 🔄 After Adding Fingerprints:

### Clean & Rebuild:
```powershell
flutter clean
flutter pub get
cd android
.\gradlew clean
cd ..
flutter run
```

---

## ✅ كيف تعرف أن كل شيء صحيح:

بعد إضافة الـ fingerprints وتحميل google-services.json الجديد:

1. شغّل التطبيق
2. اضغط "تسجيل الدخول بحساب جوجل"
3. يجب أن تظهر نافذة اختيار حساب Google
4. اختر حسابك
5. يجب أن يدخل التطبيق بنجاح

---

## 🆘 إذا ما زالت المشكلة:

### Check 1: SHA Fingerprints
```powershell
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```
تأكد أن SHA-1 و SHA-256 مطابقة للموجودة في Firebase

### Check 2: Google Services
```powershell
Get-Content "android\app\google-services.json" -Raw
```
تأكد أن الملف محدّث بعد إضافة fingerprints

### Check 3: Google Sign-In Enabled
- Firebase Console → Authentication → Sign-in methods
- Google يجب أن يكون "Enabled"

---

## 📝 ملاحظات:

1. **Debug Keystore**: الـ fingerprints الحالية من Debug keystore
   - تُستخدم للتطوير فقط
   - عند النشر للـ Production، ستحتاج fingerprints من Release keystore

2. **OAuth Client ID**: موجود بالفعل في google-services.json
   - لا تحتاج إضافته يدوياً
   - يُضاف تلقائياً عند تحميل google-services.json الجديد

3. **Multiple Fingerprints**: يمكنك إضافة عدة fingerprints
   - Debug keystore للتطوير
   - Release keystore للإنتاج
   - Team members keystores

---

## 🎉 بعد الإصلاح:

التطبيق سيعمل بنجاح:
- ✅ Admin Login (kerolesmored@gmail.com)
- ✅ Teacher Login (any Gmail account added by admin)
- ✅ Google Sign-In سلس وسريع

---

**هذه الخطوة الأخيرة المطلوبة لتشغيل التطبيق! 🚀**
