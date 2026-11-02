# 🚀 أوامر رفع Cloud Function - نسخ ولصق مباشر

## ⚠️ **مهم جداً:**
- استخدم **Command Prompt (CMD)** وليس PowerShell
- أو استخدم علامات التنصيص في PowerShell

---

## 📋 **الأوامر الكاملة (نسخ ولصق)**

### **1️⃣ فتح Command Prompt**

اضغط `Win + R` ثم اكتب: `cmd`

---

### **2️⃣ التحقق من وجود Node.js**

```cmd
node --version
```

**الناتج المتوقع:**
```
v20.x.x
```

**إذا لم يكن مثبت:**
- حمل من: https://nodejs.org
- اختر LTS
- أعد تشغيل الكمبيوتر بعد التثبيت

---

### **3️⃣ التحقق من Firebase CLI**

```cmd
firebase --version
```

**إذا لم يكن مثبت:**
```cmd
npm install -g firebase-tools
```

---

### **4️⃣ تسجيل الدخول في Firebase**

```cmd
firebase login
```

- سيفتح متصفح
- سجل دخول بحساب: **kerolesmored@gmail.com**
- اضغط "السماح"

---

### **5️⃣ الانتقال لمجلد المشروع**

```cmd
cd W:\projects\mallawistudy
```

---

### **6️⃣ التحقق من المشروع الحالي**

```cmd
firebase projects:list
```

**يجب أن ترى:**
```
┌─────────────────┬────────────────┬──────────────────┐
│ Project Display │ Project ID     │ Resource         │
│ Name            │                │ Location ID      │
├─────────────────┼────────────────┼──────────────────┤
│ e-learning      │ e-learning-    │ [Not specified]  │
│                 │ 24acd          │                  │
└─────────────────┴────────────────┴──────────────────┘
```

---

### **7️⃣ رفع Cloud Function (الأمر الرئيسي)**

**في CMD:**
```cmd
firebase deploy --only functions
```

**في PowerShell:**
```powershell
firebase deploy --only "functions"
```

**أو:**
```powershell
firebase deploy '--only' 'functions'
```

---

### **⏳ انتظر 2-3 دقائق...**

**الناتج المتوقع:**
```
=== Deploying to 'e-learning-24acd'...

i  deploying functions
i  functions: ensuring required API cloudfunctions.googleapis.com is enabled...
i  functions: ensuring required API cloudbuild.googleapis.com is enabled...
✔  functions: required API cloudfunctions.googleapis.com is enabled
✔  functions: required API cloudbuild.googleapis.com is enabled
i  functions: preparing codebase default for deployment
i  functions: preparing functions directory for uploading...
i  functions: packaged functions (9.65 KB) for uploading
✔  functions: functions folder uploaded successfully
i  functions: creating Node.js 20 function sendNotificationToUsers(us-central1)...
✔  functions[sendNotificationToUsers(us-central1)]: Successful create operation.

✔  Deploy complete!

Project Console: https://console.firebase.google.com/project/e-learning-24acd/overview
```

---

### **8️⃣ التحقق من نجاح الرفع**

```cmd
firebase functions:list
```

**الناتج المتوقع:**
```
┌─────────────────────────────┬─────────────┬───────┐
│ Function                    │ Region      │ State │
├─────────────────────────────┼─────────────┼───────┤
│ sendNotificationToUsers     │ us-central1 │ ACTIVE│
└─────────────────────────────┴─────────────┴───────┘
```

---

## ✅ **إذا نجح الرفع**

🎉 **تهانينا!** Cloud Function الآن تعمل

**اختبر الإشعارات:**
1. سجل دخول كمدرس (kerolesmored@gmail.com)
2. المزيد → الإشعارات → (+)
3. اختر "جميع المستخدمين"
4. اكتب رسالة اختبار
5. أرسل

**راقب Logs:**
```cmd
firebase functions:log --only sendNotificationToUsers
```

---

## ❌ **حل الأخطاء الشائعة**

### **خطأ 1: Billing account required**

```
Error: Your project must be on the Blaze (pay-as-you-go) plan
```

**الحل:**
1. افتح: https://console.firebase.google.com/project/e-learning-24acd/usage
2. Settings → Usage and Billing
3. Modify plan → Blaze Plan
4. لا تقلق: الاستخدام العادي مجاني

---

### **خطأ 2: Permission denied**

```
Error: HTTP Error: 403, Permission denied
```

**الحل:**
```cmd
firebase logout
firebase login --reauth
```

---

### **خطأ 3: PowerShell لا يتعرف على الأمر**

```
Error: Cannot understand what targets to deploy
```

**الحل:**
استخدم CMD بدلاً من PowerShell:
```cmd
cmd
cd W:\projects\mallawistudy
firebase deploy --only functions
```

---

### **خطأ 4: Node.js غير مثبت**

```
'npm' is not recognized as an internal or external command
```

**الحل:**
1. حمل Node.js: https://nodejs.org/en/download/
2. اختر Windows Installer (.msi)
3. ثبته
4. **أعد تشغيل الكمبيوتر**
5. افتح CMD جديد وحاول مرة أخرى

---

### **خطأ 5: Firebase CLI غير مثبت**

```
'firebase' is not recognized as an internal or external command
```

**الحل:**
```cmd
npm install -g firebase-tools
```

انتظر حتى ينتهي، ثم:
```cmd
firebase --version
```

---

## 🎯 **خطوات الاختبار الكامل**

بعد نجاح الرفع:

### **1. من Firebase Console:**

افتح: https://console.firebase.google.com/project/e-learning-24acd/functions

يجب أن ترى:
- ✅ **sendNotificationToUsers**
- Region: us-central1
- Status: ACTIVE

---

### **2. من التطبيق:**

**كمدرس:**
1. سجل دخول (kerolesmored@gmail.com / 469369219)
2. المزيد → الإشعارات
3. (+) إشعار جديد
4. اختر "جميع المستخدمين"
5. اكتب: "اختبار النظام ✅"
6. أرسل

**كطالب:**
1. سجل دخول بحساب طالب
2. يجب أن ترى إشعار push
3. افتح التطبيق
4. أيقونة الجرس (🔔) يجب أن يكون عليها badge
5. اضغط على الجرس
6. يجب أن ترى الإشعار

---

### **3. من Firebase Logs:**

```cmd
firebase functions:log --only sendNotificationToUsers --limit 50
```

**يجب أن ترى:**
```
📨 New notification created: xxxxx
Target type: all_users
✅ Found 5 tokens to send to
📤 Batch 1: 5 success, 0 failed
✅ Notification sent: 5 success, 0 failed
🎉 Notification processing completed
```

---

## 📊 **معلومات إضافية**

### **تكلفة Cloud Functions:**

- ✅ **أول 2 مليون استدعاء شهرياً: مجاناً**
- ✅ **400,000 GB-second: مجاناً**
- ✅ **200,000 GHz-second: مجاناً**

استخدامك المتوقع:
- 100 إشعار/يوم = 3000 إشعار/شهر
- هذا **أقل من 1%** من الحد المجاني!

---

### **مراقبة الاستخدام:**

```cmd
firebase projects:get-usage
```

أو من Console:
https://console.firebase.google.com/project/e-learning-24acd/usage

---

## 📞 **إذا احتجت مساعدة**

**شارك معي:**
1. لقطة شاشة من CMD
2. نص الخطأ الكامل
3. ناتج هذا الأمر:
```cmd
firebase --version
node --version
npm --version
```

---

**🎊 بالتوفيق في رفع Cloud Function!**

بعد الرفع، نظام الإشعارات سيعمل بشكل كامل وتلقائي 🚀
