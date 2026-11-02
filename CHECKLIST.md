# ✅ Pre-Run Checklist - قائمة التحقق قبل التشغيل

## قبل flutter run:

### 1. Firebase Console Setup:
- [ ] SHA-1 مُضاف: `B4:79:86:0C:A8:86:B8:88:5C:62:67:2D:67:8D:EA:C4:AC:83:D9:2A`
- [ ] SHA-256 مُضاف: `0B:A9:B1:79:6E:95:5D:F4:50:F9:65:E1:C9:66:4C:A4:6F:7B:9A:36:41:A5:65:C5:38:CE:90:C7:A7:A9:AA:39`
- [ ] Google Sign-In مُفعّل في Authentication → Sign-in methods
- [ ] google-services.json محدّث ومحمّل

### 2. Code Setup:
- [✅] Admin route مُضاف في app_router.dart
- [✅] Deprecated files محذوفة (login_form, register_form, etc.)
- [✅] Google Sign-In dependency مُضافة
- [✅] Google Services plugin مُفعّل

### 3. Build Configuration:
- [✅] play-services-auth:20.7.0 مُضاف
- [✅] google-services plugin enabled
- [✅] crashlytics plugin enabled

---

## Quick Test Commands:

### Clean & Build:
```powershell
flutter clean
flutter pub get
cd android
.\gradlew clean
cd ..
flutter run
```

---

## Test Scenarios:

### ✅ Test 1: Admin Login
```
1. فتح التطبيق
2. اضغط "تسجيل الدخول بحساب جوجل"
3. اختر kerolesmored@gmail.com
Expected: Admin Dashboard يفتح
```

### ✅ Test 2: Add Teacher
```
1. من Admin Dashboard
2. اضغط FAB (+)
3. أدخل بيانات مدرس
4. اضغط "إضافة المدرس"
Expected: المدرس يظهر في القائمة
```

### ✅ Test 3: Teacher Login
```
1. سجل خروج
2. اضغط "تسجيل الدخول بحساب جوجل"
3. اختر حساب المدرس المضاف
Expected: Teacher Dashboard يفتح
```

### ✅ Test 4: Reject Unknown User
```
1. سجل خروج
2. اضغط "تسجيل الدخول بحساب جوجل"
3. اختر حساب غير مسجل
Expected: رسالة خطأ تظهر
```

---

## 🔴 Common Errors & Solutions:

### Error: "Firebase Auth error during Google sign-in"
**الحل**: أضف SHA fingerprints في Firebase Console

### Error: "PlatformException"
**الحل**: تأكد من تحديث google-services.json بعد إضافة fingerprints

### Error: "Sign-in failed"
**الحل**: 
1. تأكد من تفعيل Google Sign-In في Firebase
2. Clean & rebuild

---

## 📊 Success Indicators:

عند نجاح Setup:
- ✅ Google Sign-In dialog يظهر
- ✅ يمكن اختيار الحساب
- ✅ Admin يدخل لـ Dashboard
- ✅ Teachers يدخلون لـ Dashboard
- ✅ Unknown users يُرفضون

---

## 📚 للمزيد من التفاصيل:

- `FIREBASE_SETUP_REQUIRED.md` - خطوات Firebase التفصيلية
- `SHA_FINGERPRINTS.txt` - الـ fingerprints
- `SUMMARY_AR.md` - ملخص كامل
- `QUICK_START.md` - دليل سريع
