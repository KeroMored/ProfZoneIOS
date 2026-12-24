# 🚀 LiveKit Deployment - Manual Steps

## ✅ Your LiveKit Credentials:
```
URL: wss://profzone-owjh3vs5.livekit.cloud
API Key: APIRdcw3J6hT7BK
API Secret: mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC
```

---

## 🎯 Option 1: Automated (Recommended)

في PowerShell، شغّل الملف الجاهز:

```powershell
cd w:\projects\mallawistudy
.\DEPLOY_LIVEKIT_NOW.bat
```

**هيعمل كل حاجة تلقائياً! ⚡**

---

## 🔧 Option 2: Manual (Step by Step)

إذا كنت تفضل التنفيذ اليدوي، شغّل الأوامر دي بالترتيب:

### الخطوة 1: Configure Firebase
```powershell
cd w:\projects\mallawistudy

firebase functions:config:set livekit.url="wss://profzone-owjh3vs5.livekit.cloud"
firebase functions:config:set livekit.api_key="APIRdcw3J6hT7BK"
firebase functions:config:set livekit.api_secret="mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC"
```

### الخطوة 2: Verify Config
```powershell
firebase functions:config:get
```

**المتوقع:** لازم تشوف:
```json
{
  "livekit": {
    "url": "wss://profzone-owjh3vs5.livekit.cloud",
    "api_key": "APIRdcw3J6hT7BK",
    "api_secret": "mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC"
  }
}
```

### الخطوة 3: Install LiveKit SDK
```powershell
cd functions
npm install livekit-server-sdk
cd ..
```

### الخطوة 4: Deploy Functions
```powershell
firebase deploy --only functions
```

**ملحوظة:** أول deploy ممكن ياخد 3-5 دقائق ⏱️

### الخطوة 5: Deploy Firestore Rules
```powershell
firebase deploy --only firestore:rules
```

---

## ✅ Verification

بعد الـDeploy:

### 1. Check Firebase Console
```
https://console.firebase.google.com/
→ Select Project
→ Functions
→ لازم تشوف 4 functions:
  ✅ createLiveToken
  ✅ grantMic
  ✅ revokeMic
  ✅ livekitWebhook
```

### 2. Test in App
```powershell
flutter run
```

#### للمدرس:
1. Login كمدرس
2. اضغط "اللايفات"
3. اضغط "لايف جديد"
4. أدخل عنوان اللايف
5. اضغط "بدء البث"
6. ✅ لازم الكاميرا تفتح!

#### للطالب:
1. Login كطالب
2. اضغط زرار "البث المباشر"
3. لازم تشوف اللايف النشط
4. اضغط "انضم الآن"
5. ✅ لازم تشوف فيديو المدرس!

---

## 🐛 Troubleshooting

### مشكلة: "Failed to get token"
```
الحل:
1. تأكد من firebase functions:config:get
2. تأكد من deploy نجح
3. شوف Firebase Console → Functions → Logs
```

### مشكلة: "Cannot connect to room"
```
الحل:
1. تأكد من LiveKit URL صحيح (wss:// مش https://)
2. تأكد من API Key و Secret صحيحين
3. جرّب من LiveKit Dashboard: Test Connection
```

### مشكلة: Deploy فشل
```
الحل:
1. تأكد إنك مسجل دخول: firebase login
2. تأكد من المشروع الصح: firebase use --add
3. جرّب تاني: firebase deploy --only functions
```

---

## 📊 Expected Output

### بعد Config:
```
✔ Functions config updated.
```

### بعد npm install:
```
added 50 packages in 10s
```

### بعد Functions Deploy:
```
✔ functions[createLiveToken]: Successful create operation.
✔ functions[grantMic]: Successful create operation.
✔ functions[revokeMic]: Successful create operation.
✔ functions[livekitWebhook]: Successful create operation.
```

### بعد Rules Deploy:
```
✔ firestore: released rules firestore.rules to cloud.firestore
```

---

## 🎉 Success!

لما تشوف كل الـcheckmarks دي → **يبقى خلصت! 🚀**

**يلا جرّب التطبيق دلوقتي!**

```powershell
flutter run
```

---

## 📝 Notes

- الـAPI Secret محفوظ بأمان في Firebase Config
- مش هيظهر في الكود أبداً ✅
- لو عايز تغيره، اعمل config:set تاني
- Functions هتبقى في region `us-central1`

---

## 🆘 Need Help?

لو في أي مشكلة:
1. شوف Firebase Console → Functions → Logs
2. شوف Flutter console للـerrors
3. تأكد من الـpermissions في AndroidManifest.xml

**كل حاجة جاهزة! 🎊**
