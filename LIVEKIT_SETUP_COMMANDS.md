# 🚀 LiveKit Setup Commands - نفذها بالترتيب

## ✅ المعلومات اللي عندك:
```
URL: wss://profzone-owjh3vs5.livekit.cloud
API Key: APIxeYDawsoqkxp
API Secret: (موجود عندك)
```

---

## الخطوة 1️⃣: Configure Firebase Functions

افتح PowerShell وشغّل الأوامر دي **بالترتيب**:

```powershell
# 1. انتقل لمجلد المشروع
cd w:\projects\mallawistudy

# 2. اضبط LiveKit URL
firebase functions:config:set livekit.url="wss://profzone-owjh3vs5.livekit.cloud"

# 3. اضبط API Key
firebase functions:config:set livekit.api_key="APIxeYDawsoqkxp"

# 4. اضبط API Secret (ضع الـSecret الحقيقي بدل النقط)
firebase functions:config:set livekit.api_secret="YOUR_ACTUAL_SECRET_HERE"

# 5. تأكد من الإعدادات
firebase functions:config:get
```

**ملحوظة مهمة:** في الخطوة 4، استبدل `YOUR_ACTUAL_SECRET_HERE` بالـSecret الكامل اللي عندك (الحاجة اللي فيها النقط ••••)

---

## الخطوة 2️⃣: Install LiveKit SDK

```powershell
# ادخل مجلد functions
cd functions

# نصّب livekit-server-sdk
npm install livekit-server-sdk

# ارجع للمجلد الرئيسي
cd ..
```

---

## الخطوة 3️⃣: Deploy to Firebase

```powershell
# Deploy جميع الـFunctions (أول مرة)
firebase deploy --only functions

# أو Deploy واحدة واحدة (أسرع):
firebase deploy --only functions:createLiveToken
firebase deploy --only functions:grantMic
firebase deploy --only functions:revokeMic
firebase deploy --only functions:livekitWebhook
```

**متوقع:** الـDeploy ممكن ياخد 3-5 دقائق أول مرة ⏱️

---

## الخطوة 4️⃣: Deploy Firestore Rules

```powershell
firebase deploy --only firestore:rules
```

---

## الخطوة 5️⃣: Test!

```powershell
flutter run
```

---

## ✅ Verification Checklist

بعد الـDeploy، تأكد من:

### في Firebase Console:
1. افتح https://console.firebase.google.com/
2. اختار المشروع `mallawi-study` (أو اسم مشروعك)
3. اذهب إلى **Functions**
4. لازم تلاقي 4 functions:
   - ✅ `createLiveToken`
   - ✅ `grantMic`
   - ✅ `revokeMic`
   - ✅ `livekitWebhook`

### في التطبيق:
1. Login كمدرس
2. اضغط "اللايفات"
3. اضغط "لايف جديد"
4. لو قدرت تعمل لايف → Firebase config شغال ✅
5. لو ظهرلك error "Failed to get token" → راجع الـconfig

---

## 🔧 Troubleshooting

### لو الـDeploy فشل:

```powershell
# تأكد إنك مسجل دخول
firebase login

# تأكد من المشروع الصح
firebase use --add

# حاول تاني
firebase deploy --only functions
```

### لو الـconfig مش ظاهر:

```powershell
# شوف الـconfig الحالي
firebase functions:config:get

# لو فاضي، اعمله set تاني
firebase functions:config:set livekit.url="wss://profzone-owjh3vs5.livekit.cloud"
```

---

## 📝 Notes

- الـAPI Secret **مهم جداً** - احفظه في مكان آمن
- لو نسيت الـSecret، اعمل Generate جديد من LiveKit Dashboard
- الـFunctions هتبقى في region `us-central1` by default
- أول deploy ممكن ياخد وقت، الباقي هيكون أسرع

---

## 🎯 Next Steps بعد الـDeploy

1. جرّب إنشاء لايف من المدرس
2. جرّب الانضمام من الطالب
3. جرّب رفع اليد
4. جرّب المايك

**كل حاجة لازم تشتغل! 🚀**
