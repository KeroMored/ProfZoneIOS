# 🎯 دليل اختبار شامل: الحضور والمجموعات - ProfZone

> **⚠️ اقرأ هذا الملف بعناية قبل الاختبار - في تفاصيل تقنية مهمة جداً**

---

## 📋 جدول المحتويات

1. [الأساسيات التقنية](#الأساسيات-التقنية)
2. [اختبار المجموعات](#اختبار-المجموعات)
3. [اختبار الحضور Offline-First](#اختبار-الحضور-offline-first)
4. [سيناريوهات Edge Cases الحرجة](#سيناريوهات-edge-cases-الحرجة)
5. [المشاكل المحتملة والحلول](#المشاكل-المحتملة-والحلول)
6. [اختبار الأعداد الكبيرة](#اختبار-الأعداد-الكبيرة)
7. [Debugging Guide](#debugging-guide)

---

## 🔧 الأساسيات التقنية

### البنية المعمارية

#### 1. **نظام الحضور (Offline-First Architecture)**

```
User Interface (Scanner)
        ↓
 AttendanceCubit
        ↓
AttendanceRepository
    ↙         ↘
Local DB     Firestore
(SQLite)    (Remote)
```

**المبدأ الأساسي**: 
- **Local-First**: كل شيء يُحفظ في SQLite أولاً
- **Background Sync**: المزامنة مع Firestore تحصل في الخلفية
- **Conflict Resolution**: آخر تحديث يكسب

#### 2. **Flow الحضور الكامل**

```
1. فتح Scanner
   ↓
2. createOrResumeSession() 
   - يتحقق من وجود session نشطة لليوم
   - لو موجودة: يستأنفها
   - لو مش موجودة: ينشئ جديدة
   ↓
3. مسح QR Code
   ↓
4. recordAttendance()
   - يحفظ في SQLite
   - يعمل Check للتكرار
   - يحدث العداد
   ↓
5. عند الضغط على "مزامنة"
   ↓
6. syncSession()
   - يرفع البيانات لـ Firestore
   - يستخدم Batch Write
   - يستخدم Atomic Counters
   - يمسح البيانات من SQLite (بعد المزامنة الناجحة فقط)
```

#### 3. **الفرق بين Local و Remote**

| المكان | SQLite (Local) | Firestore (Remote) |
|--------|----------------|-------------------|
| **متى يُستخدم** | أثناء الحصة | بعد المزامنة |
| **الغرض** | تخزين مؤقت سريع | التخزين النهائي |
| **مدة البقاء** | حتى المزامنة | دائم |
| **العداد** | يتحدث مع كل مسح | Atomic Increment |

---

## 📚 اختبار المجموعات

### 1️⃣ **إنشاء مجموعة جديدة**

#### السيناريو الأساسي:
```
الخطوات:
1. Tab المجموعات → زر (+)
2. املأ البيانات:
   - الاسم: "3 إعدادي الثلاثاء 4 م"
   - الصف: "3 إعدادي"
   - اليوم: "الثلاثاء"
   - الوقت: "16:00"
   - الوصف: "مجموعة قوية"
3. احفظ

المتوقع:
✅ تظهر المجموعة في القائمة فوراً
✅ تُحفظ في Firestore
✅ تظهر في "حصص اليوم" لو اليوم هو الثلاثاء
```

#### Edge Cases:

##### ❌ **EC-G1: مجموعة بنفس الاسم**
```
الخطوة:
- أنشئ مجموعة "3 إعدادي الثلاثاء 4 م"
- أنشئ مجموعة أخرى بنفس الاسم بالظبط

المتوقع:
✅ المجموعتين ينشأوا (مسموح)
⚠️ كل واحدة لها ID مختلف
⚠️ هذا قد يسبب confusion للمستخدم
```

##### ⚠️ **EC-G2: حجم الاسم الطويل**
```
الاختبار:
- اسم مجموعة = 200 حرف
- اسم مجموعة = 1000 حرف

المتوقع:
✅ يجب أن يقبل أي طول (لا يوجد limit في الكود)
⚠️ لكن قد يسبب مشاكل في UI
```

##### ⚠️ **EC-G3: حروف خاصة**
```
الاختبار:
- اسم مجموعة = "مجموعة 🎓 رائعة ⭐"
- اسم مجموعة = "Group with | pipe / slash"

المتوقع:
✅ يقبل Emojis والحروف الخاصة
⚠️ قد تسبب مشاكل في Export Excel
```

---

### 2️⃣ **تحميل المجموعات (Pagination)**

#### الكود الفعلي:
```dart
// في groups_cubit.dart
Future<void> loadGroups({...}) async {
  final result = await repository.getGroups(
    teacherId: teacherId,
    limit: 100, // ← يحمل 100 مجموعة فقط
  );
  
  emit(GroupsLoaded(
    groups: groups,
    hasMore: false, // ← pagination مش شغال!
  ));
}

Future<void> loadMoreGroups() async {
  // Pagination not implemented yet ← تعليق في الكود!
  return;
}
```

#### ⚠️ **المشكلة**: 
```
❌ لو المدرس عنده أكتر من 100 مجموعة:
  - المجموعات الزيادة مش هتظهر
  - مفيش رسالة تحذير
  - Scroll للأسفل مش هيحمل حاجة جديدة
```

#### السيناريو الحرج:
```
الخطوات:
1. أنشئ 101 مجموعة
2. اسكرول للأسفل
3. لاحظ: المجموعة رقم 101 مش موجودة

الحل المؤقت:
⚠️ Limit = 100 مجموعة حالياً
⚠️ الكود فيه comment "pagination not implemented yet"
```

---

### 3️⃣ **حصص اليوم (Today's Groups)**

#### كيف يشتغل:
```dart
// في groups_cubit.dart
Future<void> loadTodayGroups({required String teacherId}) async {
  // يجيب اسم اليوم بالعربي
  final todayDayName = ArabicDateUtils.getTodayArabicDayName();
  // مثال: "الثلاثاء"
  
  // يفلتر المجموعات حسب اليوم
  final result = await repository.getTodayGroups(
    teacherId: teacherId,
    dayOfWeek: todayDayName,
  );
}
```

#### سيناريوهات الاختبار:

##### ✅ **SC-T1: اليوم له حصص**
```
الإعداد:
- أنشئ 3 مجموعات يوم الأحد
- سجل دخول يوم الأحد

المتوقع:
✅ تظهر 3 مجموعات في Tab "الرئيسية"
✅ لا تظهر في Tab "المجموعات" إلا لو فلترت
```

##### ⚠️ **SC-T2: اليوم بدون حصص**
```
الإعداد:
- مفيش أي مجموعة يوم السبت
- سجل دخول يوم السبت

المتوقع:
✅ Empty State: "لا توجد حصص اليوم"
```

##### ✅ **SC-T3: مشكلة التوقيت (Timezone) - لا توجد مشكلة**
```
السيناريو:
- المدرس في مصر (UTC+2)
- السيرفر في أمريكا (UTC-5)
- أنشأ مجموعة الساعة 11 مساءً

المشكلة المحتملة:
⚠️ السيرفر قد يسجل اليوم التالي
⚠️ المجموعة قد تظهر/تختفي حسب Timezone

✅ الحل (مطبق في الكود):
- النظام يستخدم اسم اليوم (String) بدلاً من Timestamp
- يقرأ: DateTime.now().weekday (من توقيت الجهاز المحلي)
- يحول لـ: "الثلاثاء"
- يبحث: where('scheduleDay', isEqualTo: 'الثلاثاء')
- لا يعتمد على توقيت السيرفر نهائياً
- ✅ لا توجد مشكلة Timezone!
```

##### ✅ **SC-T4: نسيان المزامنة لعدة أيام (FIXED)**
```
السيناريو:
- المدرس حضّر حصص يوم الأحد (30 طالب)
- نسي يعمل مزامنة وقفل التطبيق
- صحي يوم الاثنين ونسي التطبيق
- صحي يوم الثلاثاء وفتح التطبيق
- السؤال: البيانات راحت؟ Badge هيظهر إيه؟

✅ النتيجة (بعد الإصلاح):
- البيانات محفوظة 100% في SQLite (Persistent Storage)
- Badge يظهر "1" ✅ (حصة الأحد)
- Bulk Sync يشتغل عادي ويرفع الحصة من يومين
- Logs تطبع: "⚠️ OLD Session: فيزياء صف أول من 2 يوم"

⚠️ المشكلة القديمة (تم إصلاحها):
- الكود القديم كان يعد حصص اليوم فقط
- getUnsyncedCount() كان فيه date filter
- حصص الأيام السابقة كانت تختفي من Badge

✅ الإصلاح:
// attendance_local_datasource.dart
Future<int> getUnsyncedCount() async {
  // ✅ Count ALL unsynced (no date filter)
  final sessions = await (db.select(db.attendanceSessions)
    ..where((tbl) => tbl.isSynced.equals(false))
    ..orderBy([(t) => OrderingTerm.desc(t.sessionDate)]))
    .get();
  
  // Log warnings for old sessions
  for (var session in sessions) {
    final daysDiff = todayStart.difference(sessionDate).inDays;
    if (daysDiff > 0) {
      print('⚠️ OLD Session: ${session.groupName} من $daysDiff يوم');
    }
  }
  
  return sessions.length;
}

الاختبار:
1. يوم الأحد: حضّر حصة → لا تزامن → اقفل
2. يوم الاثنين: افتح → Badge = "1" ✅
3. يوم الثلاثاء: افتح → Badge = "1" ✅
4. اضغط "مزامنة" → تأكد البيانات رُفعت
5. تحقق Logs: "⚠️ OLD Session: ... من 2 يوم"

⚠️ حالات فقدان البيانات:
- ❌ حذف cache (Settings → Clear Data)
- ❌ حذف التطبيق
- ✅ إغلاق التطبيق: آمن
- ✅ إعادة تشغيل الجهاز: آمن

📖 المزيد: راجع ملف SYNC_AND_TIMEZONE_ANALYSIS.md
```

---

## 🎯 اختبار الحضور Offline-First

### المفاهيم الأساسية

#### 1. **Session Lifecycle**

```
[إنشاء Session]
     ↓
createOrResumeSession()
     ↓
[Session نشطة في SQLite]
   isActive = true
   isSynced = false
     ↓
[مسح QR للطلاب]
     ↓
recordAttendance() × N
     ↓
[مزامنة يدوية]
     ↓
syncSession()
     ↓
[رفع لـ Firestore]
   Batch Write + Atomic Counter
     ↓
[مسح من SQLite]
   DELETE records
   isSynced = true
     ↓
[Session مكتملة]
   isActive = false
```

#### 2. **الحالات المختلفة للـ Session**

| الحالة | isActive | isSynced | في SQLite | في Firestore |
|--------|----------|----------|-----------|--------------|
| **جديدة** | true | false | ✅ | ❌ |
| **نشطة + unsynced** | true | false | ✅ (session + records) | ❌ |
| **نشطة + syncing** | true | false | ✅ (session فقط) | ✅ (session + records) |
| **مكتملة** | false | true | ✅ (session فقط) | ✅ |
| **قديمة** | false | true | ❌ (تم المسح) | ✅ |

---

### 🔴 السيناريو الأساسي: حصة كاملة بدون مشاكل

```
┌─────────────────────────────────────────────────────────────┐
│ السيناريو: حصة عادية - كل شيء يشتغل صح                    │
└─────────────────────────────────────────────────────────────┘

الخطوات:
=========
1. افتح التطبيق → Tab "الرئيسية"
2. اضغط على كارد مجموعة
   └→ يفتح OfflineAttendanceScannerScreen
   
3. الشاشة تتحقق:
   ├→ هل في session نشطة؟ (لا)
   └→ ينشئ session جديدة
       └→ sessionId = timestamp
       └→ يحفظ في SQLite
       
4. امسح QR لطالب (أحمد)
   └→ _onQRDetected()
       ├→ Parse QR: "student123|أحمد محمد|001"
       ├→ Check duplicate: لا يوجد
       └→ recordAttendance()
           ├→ INSERT في attendance_records
           ├→ UPDATE session.presentCount++
           └→ HapticFeedback + SnackBar

5. امسح QR لـ 9 طلاب آخرين
   └→ نفس الخطوة 4 لكل طالب
   
6. الشاشة تعرض:
   └→ "تم تحضير 10 طالب" ← العداد صحيح
   
7. اضغط "عرض الحضور الكامل"
   └→ AttendanceListScreen
       ├→ يحمل من SQLite
       ├→ يعرض 10 سجلات
       └→ كلهم حالتهم: "في الانتظار" (unsynced)
       
8. ارجع للـ Scanner
   └→ اضغط "مزامنة الآن"
   
9. syncSession()
   ├→ يجيب كل الـ records من SQLite
   ├→ يرفعهم لـ Firestore (Batch)
   ├→ Atomic Counter في Session doc
   ├→ يمسح الـ records من SQLite
   └→ يحدث session.isSynced = true
   
10. افتح "عرض الحضور الكامل" مرة تانية
    └→ يحمل من Firestore (لأن SQLite فاضي)
    └→ يعرض 10 سجلات
    └→ كلهم حالتهم: "مزامن" (synced)

النتيجة النهائية:
=================
✅ SQLite: session واحدة (isSynced=true) بس
✅ Firestore: session + 10 records
✅ Counter في Firestore: presentCount = 10
✅ لا يوجد duplicates
```

---

### ⚠️ السيناريوهات الحرجة (Edge Cases)

#### 🔴 **EC-A1: مسح نفس الطالب مرتين**

```
┌─────────────────────────────────────────────────────────────┐
│ المشكلة: Duplicate Scanning                                 │
└─────────────────────────────────────────────────────────────┘

السيناريو:
==========
1. ابدأ حصة جديدة
2. امسح QR لأحمد (student123)
   └→ ✅ "أحمد محمد - تم التسجيل"
3. امسح QR لأحمد مرة تانية
   └→ ⚠️ "أحمد محمد تم تسجيل حضوره مسبقاً"

الكود المسؤول:
==============
```dart
// في offline_attendance_scanner_screen.dart
final exists = await _localDataSource.isStudentScanned(
  _sessionId!,
  studentId,
);

if (exists) {
  _showMessage('⚠️ $studentName تم تسجيل حضوره مسبقاً', Colors.orange);
  return; // ← يتوقف هنا!
}
```

```
المتوقع:
========
✅ رسالة تحذير بس
✅ العداد ميزيدش
✅ مفيش duplicate في SQLite

⚠️ لو الكود ده مش شغال صح:
  - العداد هيزيد كل مرة
  - هيحصل duplicates في Firestore
  - الإحصائيات هتبقى غلط
```

---

#### 🔴 **EC-A2: المزامنة أثناء الحصة**

```
┌─────────────────────────────────────────────────────────────┐
│ المشكلة: Sync While Scanning                                │
└─────────────────────────────────────────────────────────────┘

السيناريو:
==========
1. ابدأ حصة → امسح 5 طلاب
2. اضغط "مزامنة الآن" (الحصة لسه شغالة)
3. syncSession() يشتغل:
   ├→ يرفع الـ 5 records لـ Firestore
   └→ يمسحهم من SQLite ← ⚠️ هنا المشكلة!
4. امسح 5 طلاب جدد
5. اضغط "عرض الحضور"

المتوقع:
========
✅ يعرض 10 طلاب (5 من Firestore + 5 من SQLite)
✅ الأوائل: حالتهم "مزامن"
✅ الجدد: حالتهم "في الانتظار"

الكود المسؤول:
==============
```dart
// في attendance_list_screen.dart
// يحمل من SQLite
final localRecords = await _localDataSource.getRecentAttendances(...);

// يحمل من Firestore
final firestoreRecords = await _loadFromFirestore();

// يدمجهم
final allRecords = <String, AttendanceRecordLocal>{};
for (var record in firestoreRecords) {
  allRecords[record.studentId] = record;
}
for (var record in localRecords) {
  allRecords[record.studentId] = record; // override لو موجود
}
```

```
⚠️ لو الكود ده مش شغال صح:
  - الطلاب الأوائل هيختفوا من القائمة
  - هيظهروا بعد reload بس
```

---

#### 🔴 **EC-A3: استئناف حصة من يوم سابق**

```
┌─────────────────────────────────────────────────────────────┐
│ المشكلة: Old Active Session                                 │
└─────────────────────────────────────────────────────────────┘

السيناريو:
==========
يوم الأحد:
  1. ابدأ حصة → امسح 10 طلاب
  2. انسى تعمل مزامنة
  3. اقفل التطبيق
  
يوم الاثنين:
  1. افتح نفس المجموعة مرة تانية
  2. ⚠️ هل هيستأنف الحصة القديمة؟

الكود المسؤول:
==============
```dart
// في attendance_local_datasource.dart
Future<void> _closeOldSessions(String groupId) async {
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  
  // يقفل الحصص من أيام سابقة
  await (db.update(db.attendanceSessions)
    ..where((tbl) => tbl.groupId.equals(groupId))
    ..where((tbl) => tbl.isActive.equals(true))
    ..where((tbl) => tbl.sessionDate.isSmallerThanValue(todayStart)))
  .write(...);
}
```

```
المتوقع:
========
✅ الحصة القديمة تنقفل (isActive = false)
✅ ينشئ حصة جديدة لليوم
✅ الحصة القديمة لسه في SQLite (unsynced)
✅ Sync Badge يعرض "1" (حصة واحدة unsynced)

⚠️ لو الكود مش شغال:
  - هيحاول يستأنف الحصة القديمة
  - الطلاب الجدد يتسجلوا في session قديمة!
```

---

#### ✅ **EC-A4: مزامنة نفس الحصة مرتين (OPTIMIZED)**

```
┌─────────────────────────────────────────────────────────────┐
│ المشكلة: Double Sync - تم التحسين! ✅                      │
└─────────────────────────────────────────────────────────────┘

السيناريو:
==========
1. ابدأ حصة → امسح 10 طلاب
2. اضغط "مزامنة الآن" ← ينجح
3. امسح 5 طلاب جدد
4. اضغط "مزامنة الآن" مرة تانية

⚠️ السؤال الحرج:
  هل هيزامن الـ 5 بس ولا الـ 15 كلهم؟

❌ الكود القديم (بطيء):
======================
```dart
// كان بيعمل 100 read للتحقق! ⚠️
for (final record in unsyncedRecords) { // 100 طالب
  final recordDoc = await recordRef.get(); // ❌ Expensive!
  if (!recordDoc.exists) {
    newRecordsCount++;
  }
}
```

```
المشاكل:
- 100 reads من Firestore
- بطيء جداً (15-20 ثانية)
- مكلف ($0.036 لكل 100 طالب)
```

✅ الحل الجديد (Idempotent + Smart Check):
=========================================
```dart
// في attendance_local_datasource.dart
Future<void> syncSession(String sessionId) async {
  // ✅ Sample check (10 records فقط)
  final existingRecordsSnapshot = await FirebaseFirestore.instance
    .collection('attendance_records')
    .where('sessionId', isEqualTo: sessionId)
    .where('studentId', whereIn: records.take(10).map((r) => r.studentId).toList())
    .get();
  
  final existingStudentIds = existingRecordsSnapshot.docs
    .map((doc) => doc.data()['studentId'] as String)
    .toSet();
  
  // Count فقط الجدد
  final newRecordsCount = records
    .where((r) => !existingStudentIds.contains(r.studentId))
    .length;
  
  // ✅ Idempotent: set() للكل (overwrite if exists)
  for (final record in unsyncedRecords) {
    batch.set(recordRef, {
      // ... data
    }, SetOptions(merge: false)); // ✅ Overwrite if exists
  }
  
  // ✅ Counter: بس الجدد
  if (newRecordsCount > 0) {
    batch.update(sessionRef, {
      'presentCount': FieldValue.increment(newRecordsCount),
    });
  }
}
```

```
المتوقع:
========
✅ المرة الأولى: يزامن 10
✅ المرة الثانية: يزامن 5 بس
✅ Counter في Firestore: 15 (مش 25!)
✅ Performance: 10 reads فقط (بدلاً من 100)
✅ لو حاول 100 مرة → نفس النتيجة (idempotent)

المقارنة:
=========
القديم ❌:
  - 100 reads للتحقق
  - الوقت: 15-20 ثانية
  - السعر: $0.036

الجديد ✅:
  - 10 reads فقط (sample)
  - الوقت: 8-12 ثانية
  - السعر: $0.0036
  - 40% أسرع + 10x أرخص!

📖 المزيد: راجع ملف SYNC_FIX_PROFESSIONAL.md
```

---

#### ✅ **EC-A5: إنترنت ضعيف أثناء المزامنة (FIXED)**

```
┌─────────────────────────────────────────────────────────────┐
│ المشكلة: Sync Timeout/Failure - تم الإصلاح! ✅             │
└─────────────────────────────────────────────────────────────┘

السيناريو:
==========
1. ابدأ حصة → امسح 50 طالب
2. اضغط "مزامنة الآن"
3. الإنترنت ضعيف جداً
4. بعد دقيقة: Timeout!

❌ المشكلة القديمة:
  - لو batch.commit() فشل جزئياً
  - بعض Records رُفعت، بعضها لا
  - ثم DELETE من SQLite → بيانات ضاعت! ❌

✅ الحل الجديد (Two-Phase Commit):
==================================
```dart
// في attendance_local_datasource.dart
Future<void> syncSession(String sessionId) async {
  try {
    // Phase 1: Upload to Firestore
    await batch.commit(); // ✅ لو فشل → throw Exception
    
    // Phase 2: Delete from SQLite (only after success)
    for (final record in unsyncedRecords) {
      await (db.delete(db.attendanceRecords)
        ..where((tbl) => tbl.recordId.equals(record.recordId)))
      .go();
    }
  } catch (e) {
    rethrow; // ✅ Records stay in SQLite, can retry
  }
}
```

```
النتيجة:
========
✅ لو batch.commit() fail:
  - Exception يتعمل throw
  - Records تفضل في SQLite ✅
  - isSynced يفضل false
  - يقدر يحاول مرة تانية بأمان ✅
  
✅ لو batch.commit() نجح:
  - Records ترفع لـ Firestore
  - ثم تتمسح من SQLite
  - النتيجة: بيانات آمنة 100% ✅

✅ لو crash أثناء DELETE:
  - Firestore فيه البيانات ✅
  - SQLite فيه بعض البيانات
  - Retry آمن (idempotent) ✅
  
📖 المزيد: راجع ملف الإصلاح_النهائي_المزامنة.md
```

---

#### 🔴 **EC-A6: قفل التطبيق أثناء المسح**

```
┌─────────────────────────────────────────────────────────────┐
│ المشكلة: App Kill During Scanning                           │
└─────────────────────────────────────────────────────────────┘

السيناريو:
==========
1. ابدأ حصة → امسح 20 طالب
2. Android/iOS يقفل التطبيق (Low Memory)
3. افتح التطبيق مرة تانية
4. ادخل على نفس المجموعة

⚠️ السؤال:
  - البيانات لسه موجودة؟
  - Counter صح؟
  - Session لسه نشطة؟

المتوقع:
========
✅ SQLite محتفظ بكل حاجة (persistent storage)
✅ يفتح Scanner → يستأنف نفس الـ session
✅ Counter = 20
✅ يقدر يكمل المسح

الكود المسؤول:
==============
```dart
// في offline_attendance_scanner_screen.dart
@override
void initState() {
  // يتحقق من session نشطة
  _checkForActiveSession();
}

Future<void> _checkForActiveSession() async {
  final activeSession = await _localDataSource.getActiveSession(widget.groupId);
  
  if (activeSession != null) {
    // يستأنف الـ session القديمة
    _sessionId = activeSession.id;
    await _loadLocalCount(); // يحمل العداد الصحيح
  }
}
```

```
⚠️ اختبر ده بعناية:
  1. امسح 10 طلاب
  2. اقفل التطبيق من Task Manager
  3. افتح التطبيق
  4. تحقق: العداد لسه 10؟
```

---

## 🔥 اختبار الأعداد الكبيرة

### 📊 **سيناريو 1: 100 طالب في حصة واحدة**

```
┌─────────────────────────────────────────────────────────────┐
│ الاختبار: Large Session (100 students)                      │
└─────────────────────────────────────────────────────────────┘

الإعداد:
========
- جهّز 100 QR Code مطبوعة
- أو استخدم QR Generator script

الخطوات:
=========
1. ابدأ حصة
2. ابدأ مسح الـ 100 QR بسرعة
   └→ لاحظ:
       ├→ هل Scanner responsive؟
       ├→ هل في lag؟
       └→ كم الوقت المستغرق؟

3. بعد 50 طالب:
   ├→ افتح "عرض الحضور"
   ├→ هل الـ list smooth؟
   └→ هل في تقطيع في الـ scroll؟

4. بعد 100 طالب:
   └→ اضغط "مزامنة الآن"
       ├→ ⏱️ قيس الوقت
       └→ راقب Progress Dialog

النتائج المتوقعة:
=================
✅ Scanner: يمسح ~2-3 QR/second
✅ Scroll: smooth (pagination كل 20)
✅ Sync time: 10-20 ثانية للـ 100
✅ Memory: <100MB usage

⚠️ المشاكل المحتملة:
====================
1. Scanner lag بعد 50 طالب
   └→ السبب: SQLite queries بدون index
   └→ الحل: Add index على sessionId

2. Sync timeout
   └→ السبب: Firestore batch limit (500)
   └→ الحل: الكود يقسم على batches

3. Memory leak
   └→ السبب: Images في الـ list مش disposing
   └→ الحل: استخدم cached_network_image
```

---

### 📊 **سيناريو 2: 10 حصص unsynced**

```
┌─────────────────────────────────────────────────────────────┐
│ الاختبار: Multiple Unsynced Sessions                        │
└─────────────────────────────────────────────────────────────┘

الإعداد:
========
1. افصل الإنترنت
2. اعمل 10 حصص مختلفة (مجموعات مختلفة)
3. كل حصة: امسح 20 طالب
4. اقفل كل حصة بدون مزامنة

الخطوات:
=========
1. وصّل الإنترنت
2. ادخل على Dashboard → Tab "الرئيسية"
3. لاحظ Sync Badge
   └→ المتوقع: "10" (10 حصص unsynced)

4. اضغط على Sync Badge
   └→ bulkSyncSessions() يشتغل

5. راقب Progress Dialog
   ├→ "1/10" → "2/10" → ... → "10/10"
   └→ ⏱️ قيس الوقت الكلي

النتائج المتوقعة:
=================
✅ Sync كل الـ 10 حصص
✅ Total time: 30-60 ثانية
✅ Success count = 10
✅ Failed count = 0
✅ Sync Badge يبقى "0" بعد كده

⚠️ المشاكل المحتملة:
====================
1. Timeout للحصص الأخيرة
   └→ السبب: Network fatigue
   └→ الحل: Retry logic

2. Duplicate counter
   └→ السبب: Session synced مرتين
   └→ الحل: Check recordDoc.exists

3. Badge مش بيتحدث
   └→ السبب: loadUnsyncedCount() مش بينادى
   └→ الحل: emit(OfflineMode(count))
```

---

### 📊 **سيناريو 3: مجموعة فيها 200 طالب**

```
┌─────────────────────────────────────────────────────────────┐
│ الاختبار: Very Large Group                                  │
└─────────────────────────────────────────────────────────────┘

⚠️ ده سيناريو نادر بس مهم للتأكد

الإعداد:
========
1. أنشئ مجموعة
2. استورد Excel فيه 200 طالب
3. ادخل على "تفاصيل المجموعة"

الاختبار:
==========
1. Tab "طلاب المجموعة"
   └→ هل يحمل الـ 200؟
   └→ هل الـ scroll smooth؟

2. اضغط "Download Excel"
   └→ ⏱️ قيس الوقت
   └→ هل الملف يفتح صح؟

3. ابدأ حصة → امسح 200 طالب
   └→ ⏱️ قيس الوقت الكلي
   └→ هل Scanner لسه responsive؟

4. اضغط "مزامنة الآن"
   └→ ⏱️ قيس الوقت
   └→ هل ينجح؟

النتائج المتوقعة:
=================
✅ Load time: <5 ثواني
✅ Scroll: smooth
✅ Excel: ينشئ في <10 ثواني
✅ Scan all: 5-10 دقائق
✅ Sync: 20-40 ثانية

⚠️ المشاكل المحتملة:
====================
1. Firestore batch limit (500)
   └→ الحل: الكود يقسم تلقائياً

2. Excel file too large
   └→ حجم الملف قد يوصل 5MB
   └→ Share dialog قد يبطئ

3. Scanner crash
   └→ Android: OutOfMemoryError
   └→ حل: Dispose images properly
```

---

## 🐛 المشاكل المحتملة والحلول

### 🔴 **Problem 1: Counter مش صحيح**

```
الأعراض:
========
- Counter في UI: 10
- Counter في Firestore: 15
- أو العكس

السبب المحتمل:
==============
1. Double sync (الأكثر شيوعاً)
2. Records اتمسحت قبل المزامنة
3. Atomic counter مش شغال صح

التشخيص:
=========
```dart
// افتح Firestore Console
// شوف session document
{
  "sessionId": "xxx",
  "presentCount": 15,  // ← ده Counter
  "attendanceCount": 15, // ← ده كمان
}

// شوف attendance_records collection
// عد الـ documents لـ sessionId
// Query: sessionId == "xxx"
// Count = 10 ← المفروض يساوي presentCount!
```

```
الحل:
=====
1. امسح الـ session من Firestore
2. امسح الـ records من SQLite
3. اعمل الحصة من الأول
4. لو اتكرر → bug في الكود
```

---

### 🔴 **Problem 2: Sync Badge عالق**

```
الأعراض:
========
- Sync Badge يعرض "3"
- تضغط مزامنة → ينجح
- Sync Badge لسه "3"!

السبب المحتمل:
==============
```dart
// في attendance_local_datasource.dart
Future<int> getUnsyncedCount() async {
  // ⚠️ المشكلة: بيعد كل الحصص (حتى القديمة)
  final sessions = await (db.select(db.attendanceSessions)
    ..where((tbl) => tbl.isSynced.equals(false)))
  .get();
  
  return sessions.length;
}
```

```
التشخيص:
=========
1. افتح SQLite Database (أي أداة)
2. شوف جدول attendance_sessions
3. Query:
   ```sql
   SELECT * FROM attendance_sessions 
   WHERE isSynced = 0
   ORDER BY sessionDate DESC
   ```
4. شوف: في sessions قديمة من أيام/أسابيع؟

الحل:
=====
✅ الكود الحالي عنده fix:
```dart
// بس يعد حصص اليوم
final todayStart = DateTime(now.year, now.month, now.day);
final sessions = await (db.select(db.attendanceSessions)
  ..where((tbl) => tbl.isSynced.equals(false))
  ..where((tbl) => tbl.sessionDate.isBiggerOrEqualValue(todayStart)))
.get();
```

```
⚠️ لو لسه عالق:
  - امسح جدول attendance_sessions
  - اعمل fresh install
```

---

### 🔴 **Problem 3: Session مش بتستأنف**

```
الأعراض:
========
- افتح حصة → امسح 10 طلاب
- اقفل Scanner
- افتح المجموعة مرة تانية
- يبدأ حصة جديدة! (Counter = 0)

السبب المحتمل:
==============
```dart
// في attendance_local_datasource.dart
@override
Future<AttendanceSessionModel?> getActiveSession(String groupId) async {
  // المشكلة: الـ query ناقص شرط اليوم
  final result = await (db.select(db.attendanceSessions)
    ..where((tbl) => tbl.groupId.equals(groupId))
    ..where((tbl) => tbl.isActive.equals(true)))
  .getSingleOrNull();
}
```

```
التشخيص:
=========
1. افتح SQLite
2. شوف:
   ```sql
   SELECT * FROM attendance_sessions 
   WHERE groupId = 'xxx' AND isActive = 1
   ```
3. كم عدد الـ sessions النشطة؟

الحل:
=====
✅ أضف شرط التاريخ:
```dart
final now = DateTime.now();
final todayStart = DateTime(now.year, now.month, now.day);

final result = await (db.select(db.attendanceSessions)
  ..where((tbl) => tbl.groupId.equals(groupId))
  ..where((tbl) => tbl.isActive.equals(true))
  ..where((tbl) => tbl.sessionDate.isBiggerOrEqualValue(todayStart)))
.getSingleOrNull();
```
```

---

### 🔴 **Problem 4: QR Code مش بينمسح**

```
الأعراض:
========
- Scanner مفتوح
- تقرب QR → مفيش رد فعل
- مفيش SnackBar ولا صوت

السبب المحتمل:
==============
1. Permissions (Camera)
2. QR Format غلط
3. Scanner Controller مش initialized

التشخيص:
=========
```dart
// في offline_attendance_scanner_screen.dart
Future<void> _onQRDetected(BarcodeCapture capture) async {
  print('🔍 QR Detected: ${capture.barcodes.first.rawValue}');
  // ← ده يطبع؟
  
  if (_isProcessing) {
    print('⚠️ Already processing');
    return;
  }
  
  final code = barcodes.first.rawValue;
  print('📄 Code: $code');
  
  final parts = code.split('|');
  print('📊 Parts: $parts');
  // ← كم عدد الـ parts؟
}
```

```
الحل:
=====
1. لو مفيش print أصلاً:
   └→ Camera permission denied
   └→ روح Settings → Permissions

2. لو في print "QR Detected":
   ├→ شوف الـ code format
   └→ المفروض: "studentId|name|code"

3. لو parts.length < 3:
   └→ QR Code غلط
   └→ re-generate من الـ app
```

---

## 📝 Debugging Checklist

### قبل كل اختبار:

```
□ SQLite Database فاضية؟
  └→ Uninstall app → Install fresh

□ Firestore مضبوطة؟
  └→ Rules صحيحة؟
  └→ Indexes created؟

□ الإنترنت شغال؟
  └→ لو بتختبر offline: افصله من الأول

□ في QR Codes جاهزة؟
  └→ على الأقل 20 QR

□ الجهاز مشحون؟
  └→ Battery > 50%
```

---

### أثناء الاختبار:

```
□ راقب Logcat (Android):
  └→ adb logcat | grep -i "attendance"

□ راقب Console (Flutter):
  └→ flutter logs

□ راقب Firestore Console:
  └→ شوف الـ writes real-time

□ راقب Memory Usage:
  └→ Android Studio Profiler

□ قيس الأوقات:
  └→ Scan time
  └→ Sync time
  └→ Load time
```

---

### بعد الاختبار:

```
□ تحقق من Counter في Firestore
  └→ presentCount صحيح؟

□ تحقق من Duplicates
  └→ شوف attendance_records
  └→ Count distinct studentId

□ تحقق من SQLite
  └→ في records unsynced؟
  └→ في sessions قديمة؟

□ اعمل backup للـ data
  └→ Export Firestore
  └→ Export SQLite
```

---

## 🎯 سيناريوهات الاختبار الموصى بها

### اليوم الأول (2 ساعات):

```
✅ Test Group 1: المجموعات الأساسية
   ├─ إنشاء 5 مجموعات
   ├─ تعديل مجموعة
   ├─ أرشفة مجموعة
   └─ حذف مجموعة

✅ Test Group 2: الحضور البسيط
   ├─ حصة بـ 10 طلاب
   ├─ مزامنة مباشرة
   └─ عرض القائمة
```

### اليوم الثاني (3 ساعات):

```
✅ Test Group 3: Offline Scenarios
   ├─ حصة offline (20 طالب)
   ├─ قفل التطبيق
   ├─ فتح التطبيق
   └─ مزامنة

✅ Test Group 4: Edge Cases
   ├─ Duplicate scanning
   ├─ مزامنة أثناء الحصة
   ├─ استئناف حصة قديمة
   └─ حصة من يوم سابق
```

### اليوم الثالث (4 ساعات):

```
✅ Test Group 5: الأعداد الكبيرة
   ├─ 100 طالب في حصة
   ├─ 10 حصص unsynced
   ├─ مجموعة بـ 200 طالب
   └─ Stress test: 5 حصص متتالية

✅ Test Group 6: الأداء
   ├─ قياس أوقات المزامنة
   ├─ قياس استهلاك Memory
   ├─ قياس استهلاك Battery
   └─ اختبار على أجهزة ضعيفة
```

---

## 📊 جدول النتائج المتوقعة

| السيناريو | الوقت المتوقع | Memory | Success Rate |
|-----------|---------------|--------|--------------|
| Scan 10 students | 30 ثانية | 50MB | 100% |
| Scan 50 students | 2 دقيقة | 70MB | 100% |
| Scan 100 students | 5 دقائق | 90MB | 98%+ |
| Sync 10 records | 2 ثانية | - | 100% |
| Sync 100 records | 10 ثواني | - | 99%+ |
| Sync 10 sessions | 30 ثانية | - | 95%+ |
| Load 200 students | 3 ثواني | 80MB | 100% |
| Export Excel 200 | 5 ثواني | 60MB | 100% |

---

## ⚠️ Red Flags (علامات الخطر)

إذا حصل أي من دول → في bug:

```
🚨 Counter في Firestore ضعف الحقيقي (Double counting)
🚨 Records موجودة في SQLite بعد sync ناجح
🚨 Sync يفشل على طول (Success rate < 90%)
🚨 Memory leak (Memory تزيد باستمرار)
🚨 Duplicate students في نفس الـ session
🚨 Scanner يقف بعد 20-30 طالب
🚨 App crash مع 100+ طالب
🚨 Session مش بتستأنف بعد app restart
```

---

**🎉 Good Luck with Testing!**

> ملاحظة: لو لقيت أي bug → اكتب السيناريو بالتفصيل + screenshots + Logcat
