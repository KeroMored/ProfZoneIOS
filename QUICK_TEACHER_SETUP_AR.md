# إضافة مدرس جديد - خطوات سريعة

## الطريقة السهلة (من التطبيق)

1. **سجل دخول كـ Admin:**
   - افتح التطبيق
   - اضغط "تسجيل الدخول"
   - سجل بإيميل: `kerolesmored@gmail.com`

2. **أضف المدرس:**
   - في Admin Dashboard اضغط "إضافة مدرس"
   - أدخل: الاسم، الإيميل، رقم الهاتف
   - اضغط "إضافة"

3. **فعّل المدرس من Firebase:**
   - افتح Firebase Console
   - Firestore → `teachers` → (المدرس الجديد)
   - عدّل الحقول:
   ```json
   {
     "isActive": true,
     "subjects": ["math", "physics"],
     "grades": ["الصف الأول الثانوي", "الصف الثاني الثانوي"],
     "bio": "نبذة عن المدرس...",
     "photoUrl": "رابط الصورة (اختياري)"
   }
   ```

4. **اجعله مميز (اختياري):**
   ```json
   {
     "isFeatured": true,
     "featuredOrder": 1
   }
   ```

---

## IDs المواد المتاحة

```
"math"       → رياضيات
"physics"    → فيزياء
"chemistry"  → كيمياء
"biology"    → أحياء
"arabic"     → عربي
"english"    → إنجليزي
"french"     → فرنساوي
"cs"         → حاسب
"history"    → تاريخ
"art"        → فنية
```

---

## مثال كامل

```json
{
  "name": "د. محمد أحمد",
  "email": "mohamed@example.com",
  "phoneNumber": "+201012345678",
  "bio": "مدرس رياضيات خبرة 10 سنوات",
  "photoUrl": "https://example.com/photo.jpg",
  "subjects": ["math", "physics"],
  "grades": ["الصف الأول الثانوي", "الصف الثاني الثانوي"],
  "isActive": true,
  "isFeatured": true,
  "featuredOrder": 1
}
```

---

## ⚠️ مهم جداً

- **`isActive: true`** → المدرس لازم يكون active عشان يظهر
- **`subjects`** → لازم يكون Array فيه على الأقل مادة واحدة
- **`phoneNumber`** → لازم يبدأ بـ `+20` (كود مصر)
- **`isFeatured`** → true = يظهر في البانر المتحرك

---

## اختبار سريع

1. افتح التطبيق
2. يجب أن تفتح الصفحة الرئيسية مباشرة
3. ابحث عن اسم المدرس
4. اضغط عليه → يجب أن تفتح صفحته
5. جرب زر "اتصال" و "واتساب"

✅ تمام!
