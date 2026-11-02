# إصلاح مشاكل studentCount والـ Cache

## المشاكل:

### 1. studentCount غير دقيق
- في أماكن بتضيف طلاب بدون تحديث الـ `studentCount`
- في أماكن بتحذف طلاب بدون تنقيص الـ `studentCount`

### 2. Cache issues  
- لما تتحرك بسرعة بين الصفحات، بتشوف بيانات قديمة
- الحل: إضافة refresh mechanism

## الأماكن اللي بتضيف/تحذف طلاب:

### ✅ موجود فيها studentCount increment:
1. `add_single_student_screen.dart` - سطر 302-305
2. `link_existing_student_screen.dart` - سطر 387-390
3. `excel_parser.dart` - سطر 254-256
4. `copy_students_from_group_screen.dart` - سطر 745-748
5. `transfer_student_screen.dart` - سطر 952-966، 1019-1023

### ✅ موجود فيها studentCount decrement:
1. `group_detail_screen.dart` - سطر 686-688، 738-740 (حذف طالب)
2. `transfer_student_screen.dart` - سطر 952-956 (نقل من مجموعة)

### ❌ أماكن محتملة ناقصة:
1. أي مكان يضيف طلاب bulk بدون تحديث studentCount
2. أي مكان يحذف طلاب بدون تنقيص studentCount

## الحلول:

### 1. إضافة ServerCacheOptions لتقليل Cache
```dart
.snapshots(includeMetadataChanges: false)
```

### 2. إضافة refresh على الصفحات الرئيسية
- عمل refresh للـ cubit لما ترجع من صفحة تانية

### 3. استخدام `BlocListener` لعمل refresh تلقائي
