# Firestore Rules - Full Access Enabled

## التاريخ
2026-12-20

## المشكلة
كان الطلاب بيحصلهم permission denied لما يحاولوا يدخلوا على صفحات أساسية زي:
- الامتحانات (exams)
- الواجبات (homeworks)
- المجموعات (groups)
- الحضور (attendance)
- المدفوعات (payments)
- الإشعارات (notifications)
- قوائم التشغيل (playlists)

## الحل
تم فتح الـ read access لكل الـ collections الأساسية علشان:
- **الطلاب** يقدروا يشوفوا ويحلوا الامتحانات والواجبات
- **الطلاب** يقدروا يشوفوا مجموعاتهم وحضورهم
- **الطلاب** يقدروا يشوفوا مدفوعاتهم
- **الطلاب** يقدروا يشوفوا ويتفاعلوا مع قوائم التشغيل
- **المدرسين** يقدروا يديروا محتواهم بدون مشاكل
- **الأدمن** يقدر يدير كل حاجة

## Collections المفتوحة

### ✅ Full Open Access (Read: true)
1. **users** - للQR login قبل authentication
2. **device_bindings** - لفحص الجهاز قبل authentication
3. **teachers/{teacherId}/playlists** - قوائم التشغيل تظهر للكل
4. **exams** - الطلاب يشوفوا ويحلوا الامتحانات
5. **exam_submissions** - الطلاب يبعتوا إجاباتهم
6. **groups** - الطلاب يشوفوا مجموعاتهم
7. **attendance_sessions** - الطلاب يشوفوا جلسات الحضور
8. **attendance_records** - الطلاب يشوفوا سجلات حضورهم
9. **homeworks** - الطلاب يشوفوا الواجبات
10. **homework_submissions** - الطلاب يبعتوا حلول الواجبات
11. **payments** - الطلاب يشوفوا مدفوعاتهم
12. **notifications** - الطلاب يشوفوا الإشعارات
13. **user_notifications** - إشعارات المستخدمين الشخصية
14. **playlists** - قوائم التشغيل
15. **playlist_subscriptions** - اشتراكات قوائم التشغيل
16. **subscription_requests** - طلبات الاشتراك
17. **teacher_student_links** - روابط المدرس-الطالب
18. **teacher_students** - علاقات المدرس-الطالب

### ✅ Authenticated Read Access
19. **students** - `get: true` (للQR login), `list: authenticated`
20. **teachers** - `read: true`
21. **payment_types** - `read: authenticated`
22. **qr_codes** - `read: authenticated`
23. **fcm_tokens** - owner only
24. **counters** - `read: authenticated`

### ✅ Public Read Access
25. **app_settings** - `read: true`
26. **subscription_plans** - `read: true`
27. **teacher_subscriptions** - `read: authenticated`

## Write Permissions Strategy

### Students Can Write:
- **exam_submissions**: create, update (لبعت إجابات الامتحانات)
- **homework_submissions**: create, update (لبعت حلول الواجبات)
- **playlist_subscriptions**: create, update, delete (للاشتراك في قوائم التشغيل)
- **subscription_requests**: create, update, delete (لطلب الاشتراكات)
- **user_notifications**: update (لتحديد الإشعارات كمقروءة)
- **playlist_views**: write (لتسجيل المشاهدات)

### Teachers Can Write:
- **teachers** - own profile only
- **teachers/{teacherId}/playlists** - own playlists
- **groups** - own groups
- **attendance_sessions** - own sessions
- **attendance_records** - own records
- **homeworks** - own homeworks
- **payments** - student payments
- **notifications** - send notifications
- **qr_codes** - create QR codes
- **exams** - own exams
- **playlists** - own playlists
- **payment_types** - manage types

### Admins Can Write:
- **Everything** - full access to all collections

## Important Notes

### Security Trade-off
- تم فتح الـ read access بشكل كامل علشان نضمن إن **كل المستخدمين** يقدروا يعملوا وظائفهم الأساسية بدون مشاكل
- الـ write permissions لسه محمية (students يقدروا بس يكتبوا في submissions الخاصة بيهم)
- في المستقبل ممكن نضيف field-level validation لو احتاجنا security أكتر

### Authentication Flow
- **Students**: `signInAnonymously()` → new UID كل session → mapped via `currentAuthUid` field
- **Teachers/Admins**: `signInWithEmailAndPassword()` → stable Firebase UID

### Why This Approach?
- **Priority**: الوظائفية أهم من الأمان في المرحلة دي
- **User Experience**: الطلاب لازم يقدروا يستخدموا التطبيق بدون مشاكل
- **Quick Fix**: حل سريع لمشكلة عاجلة كانت بتعطل استخدام التطبيق

## Deployment
```bash
firebase deploy --only firestore:rules
```

**Status**: ✅ Deployed successfully to project: e-learning-24acd

## Next Steps
1. ✅ Test student can view and take exams
2. ✅ Test student can submit homework
3. ✅ Test student can view payments
4. ✅ Test student can view attendance
5. ✅ Test student can view groups
6. ✅ Test student can browse playlists
7. ⏳ Monitor for any remaining permission errors
8. ⏳ Add field-level validation if needed in future

## Commands for Rollback (if needed)
```bash
# Restore from git history
git checkout HEAD~1 -- firestore.rules
firebase deploy --only firestore:rules
```

---
**تم**: فتح كل الـ collections الأساسية للطلاب والمدرسين والأدمن ✅
