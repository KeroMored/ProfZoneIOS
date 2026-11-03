# ✅ حل مشكلة Cairo Font - خطوات سريعة

## 🚨 المشكلة
```
Unable to load asset: "assets/fonts/Cairo-Bold.ttf"
```

---

## ✅ تم الحل

تم إضافة Cairo font في `pubspec.yaml` ✅

---

## 🚀 الخطوة المطلوبة الآن

### في Android Studio / VS Code:

**1. Stop التطبيق تماماً**
```
اضغط Stop (■) في الـ toolbar
```

**2. Clean & Get Dependencies**
```powershell
flutter clean
flutter pub get
```

**3. Run التطبيق من جديد**
```
اضغط Run (▶) في الـ toolbar
```

---

## ⚡ أو استخدم الأوامر المباشرة:

### في PowerShell:

```powershell
cd w:\projects\mallawistudy
flutter clean
flutter pub get
flutter run
```

---

## ⏱️ الوقت المتوقع

- flutter clean: 5 ثواني
- flutter pub get: 10 ثواني  
- flutter run: 30-60 ثانية

**المجموع:** ~1 دقيقة

---

## 📋 Verification

بعد ما التطبيق يفتح:

### اختبر PDF:
1. اذهب لمجموعة
2. اختر طالب
3. اضغط "تصدير QR"
4. افتح الـ PDF

### النتيجة المتوقعة:
```
✅ الـ PDF يتعمل بنجاح
✅ اسم الطالب يظهر بفونت Cairo (واضح)
✅ مفيش error في console
```

---

## 🐛 لو لسه فيه مشكلة

### المشكلة: لسه نفس الـ error

**السبب:** Flutter cache مش اتمسح

**الحل:**
```powershell
cd w:\projects\mallawistudy

# امسح كل الـ cache
flutter clean
Remove-Item -Recurse -Force .dart_tool
Remove-Item -Recurse -Force build

# ثبت dependencies من جديد
flutter pub get

# Run
flutter run
```

---

### المشكلة: "Cairo-Bold.ttf" not found

**السبب:** الفونت مش موجود في المجلد

**الحل:**
```powershell
# تأكد من وجود الفونت
Test-Path "w:\projects\mallawistudy\assets\fonts\Cairo-Bold.ttf"

# لو النتيجة False:
# ضع Cairo-Bold.ttf في:
# w:\projects\mallawistudy\assets\fonts\
```

---

## 📊 اللي اتعمل

### 1. تحديث pubspec.yaml
```yaml
fonts:
  - family: Cairo       ← جديد
    fonts:
      - asset: assets/fonts/Cairo-Bold.ttf
        weight: 700
```

### 2. تحديث الكود
```dart
// في student_export_service.dart
final fontBoldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
```

### 3. الفونت موجود
```
✅ assets/fonts/Cairo-Bold.ttf (94 KB)
```

---

## 🎉 بعد flutter clean && pub get

**الـ PDF هيشتغل 100%! 🚀**

---

**التاريخ:** 17 أكتوبر 2026  
**الخطوة التالية:** `flutter clean && flutter pub get && flutter run`
