# 🔍 ميزة البحث عن الطلاب في صفحة التحضير + إصلاح عدد الطلاب

## المهام المطلوبة:

### ✅ 1. إزالة عدد الطلاب من كارد المجموعة
- **تم**: حذف Container عدد الطلاب من `group_card.dart`

---

### 🔨 2. إصلاح increment عدد الطلاب (bulk add)

#### المشكلة:
لما نضيف كذا طالب مرة واحدة للمجموعة، عدد الطلاب مش بيزيد صح

#### الحل:
نتأكد إن كل أماكن إضافة الطلاب بتزود العدد صح:

**الأماكن اللي لازم نصلحها:**

1. **`add_students_to_group_dialog.dart`**
   - لما نضيف طلاب موجودين
   - `FieldValue.increment(selectedStudents.length)` مش `increment(1)`

2. **`select_existing_students_screen.dart`**
   - لما نختار كذا طالب ونضيفهم
   - نفس الموضوع - نزود بعدد الطلاب المختارين

3. **`group_detail_screen.dart`** - `_removeStudentFromGroup`
   - لما نحذف طالب، نقلل العدد

4. **`group_detail_screen.dart`** - `_deleteStudentPermanently`
   - لما نحذف طالب نهائياً من كل المجموعات

---

### 🔍 3. إضافة Search للطلاب في صفحة التحضير

#### المطلوب:
- زرار بحث بدل علامة X في `offline_attendance_scanner_screen.dart`
- البحث يشتغل بالاسم أو الكود
- يشتغل offline (من الـ cache)
- **أقل عدد ممكن من الـ reads**

#### الحل المقترح:

1. **تحميل قائمة الطلاب مرة واحدة** عند فتح الصفحة (من الـ cache)
2. **البحث يتم local** على القائمة المحملة (بدون Firestore queries)
3. **Dialog للبحث** فيه:
   - TextField للبحث (اسم أو كود)
   - قائمة النتائج
   - لما نختار طالب، نحضره تلقائياً

#### الكود المطلوب:

```dart
// في offline_attendance_scanner_screen.dart

// 1. نحمل كل طلاب المجموعة مرة واحدة (من cache)
List<Map<String, dynamic>> _cachedStudents = [];

@override
void initState() {
  super.initState();
  _loadStudentsToCache();
}

Future<void> _loadStudentsToCache() async {
  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('teacher_student_links')
        .where('groupId', isEqualTo: widget.groupId)
        .where('teacherId', isEqualTo: widget.teacherId)
        .get(const GetOptions(source: Source.cache)); // من الـ cache فقط!
    
    _cachedStudents = snapshot.docs.map((doc) => doc.data()).toList();
    setState(() {});
  } catch (e) {
    print('⚠️ Could not load students from cache: $e');
  }
}

// 2. Dialog للبحث
Future<void> _showStudentSearchDialog() async {
  String searchQuery = '';
  
  await showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          // فلترة الطلاب local (بدون queries)
          final filteredStudents = _cachedStudents.where((student) {
            final name = (student['studentName'] as String? ?? '').toLowerCase();
            final code = (student['studentCode'] as String? ?? '').toLowerCase();
            final query = searchQuery.toLowerCase();
            return name.contains(query) || code.contains(query);
          }).toList();
          
          return AlertDialog(
            title: Text('🔍 بحث عن طالب'),
            content: Container(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // TextField للبحث
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'اكتب الاسم أو الكود',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() => searchQuery = value);
                    },
                  ),
                  SizedBox(height: 16),
                  // قائمة النتائج
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filteredStudents.length,
                      itemBuilder: (context, index) {
                        final student = filteredStudents[index];
                        return ListTile(
                          title: Text(student['studentName'] ?? ''),
                          subtitle: Text(student['studentCode'] ?? ''),
                          onTap: () {
                            // حضر الطالب
                            _markAttendanceManually(student);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء'),
              ),
            ],
          );
        },
      );
    },
  );
}

// 3. تحضير يدوي
Future<void> _markAttendanceManually(Map<String, dynamic> student) async {
  final studentId = student['studentId'] as String;
  // استخدم نفس logic التحضير الموجود
  await context.read<AttendanceCubit>().markAttendance(
    studentId: studentId,
    status: AttendanceStatus.present,
  );
}
```

---

### 💾 4. تحديث الـ Cache عند إضافة/تعديل طالب

#### المشكلة:
لما نضيف أو نعدل طالب، مش بيتحدث في الـ cache، فالبحث مش بيلاقيه

#### الحل:

**في `AddSingleStudentScreen` بعد الإضافة:**
```dart
// بعد ما نضيف الطالب في Firestore
final newStudent = await _createStudent();

// نحفظه في الـ cache
try {
  await FirebaseFirestore.instance
      .collection('students')
      .doc(newStudent.id)
      .set(newStudent.toJson(), SetOptions(merge: true));
  
  // Force write to cache
  await FirebaseFirestore.instance
      .collection('students')
      .doc(newStudent.id)
      .get(const GetOptions(source: Source.server));
} catch (e) {
  print('Cache update failed: $e');
}
```

**في `EditStudent` بعد التعديل:**
```dart
// بعد ما نعدل الطالب
await FirebaseFirestore.instance
    .collection('students')
    .doc(studentId)
    .update(updates);

// نجدد الـ cache
await FirebaseFirestore.instance
    .collection('students')
    .doc(studentId)
    .get(const GetOptions(source: Source.server));
```

---

## ملخص الخطوات:

1. ✅ حذف عدد الطلاب من كارد المجموعة
2. 🔨 إصلاح increment في كل أماكن الإضافة/الحذف
3. 🔍 إضافة زرار بحث في صفحة التحضير
4. 💾 تحديث cache عند إضافة/تعديل طالب

---

## الأولويات:

1. **إصلاح increment** (مهم جداً)
2. **إضافة Search** (مهم جداً - لو طالب نسي الكارنيه)
3. **تحديث Cache** (مهم - عشان Search يشتغل صح)
