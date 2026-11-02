# 🚀 رفع Cloud Function - 3 خطوات فقط

## ⚡ الأوامر السريعة

### **1️⃣ افتح CMD (وليس PowerShell)**

اضغط `Win + R` → اكتب `cmd` → اضغط Enter

---

### **2️⃣ انتقل لمجلد المشروع**

```cmd
cd W:\projects\mallawistudy
```

---

### **3️⃣ ارفع Cloud Function**

```cmd
firebase deploy --only functions
```

⏳ **انتظر 2-3 دقائق...**

---

## ✅ **كيف تعرف أنها نجحت؟**

ستشوف هذه الرسالة:

```
✔  functions[sendNotificationToUsers(us-central1)]: Successful create operation.
✔  Deploy complete!
```

---

## 🧪 **اختبار سريع**

1. **سجل دخول كمدرس:**
   - Email: `kerolesmored@gmail.com`
   - Password: `469369219`

2. **المزيد → الإشعارات → اضغط (+)**

3. **اختر "جميع المستخدمين"**

4. **اكتب أي رسالة واضغط "إرسال"**

5. **سجل دخول كطالب → يجب أن يوصل الإشعار 🎉**

---

## ❌ **إذا ظهر خطأ "Billing account required"**

**معناها:** محتاج تفعيل Blaze Plan (مجاني للاستخدام العادي)

**الحل:**
1. افتح: https://console.firebase.google.com
2. اختر مشروعك: **e-learning-24acd**
3. Settings → Usage and Billing
4. اضغط "Modify plan"
5. اختر **Blaze Plan**

⚠️ **لا تقلق:** الاستخدام العادي مجاني تماماً!

---

## ❌ **إذا ظهر خطأ "Permission denied"**

```cmd
firebase login --reauth
```

---

## 📞 **محتاج مساعدة؟**

شارك معي لقطة شاشة من الخطأ
