# Google Authentication Implementation - ملخص التعديلات

## التغييرات الرئيسية

### 1. تسجيل الدخول بجوجل فقط (بدلاً من Email/Password)
- تم إزالة Email/Password authentication تماماً
- Google Sign-In هو الطريقة الوحيدة للمدرسين والأدمن

### 2. نظام الأدمن
- **Admin Email**: `kerolesmored@gmail.com` (مكتوب في الكود)
- الأدمن فقط يمكنه إضافة المدرسين
- المدرسون لا يستطيعون تسجيل أنفسهم

### 3. آلية العمل

#### للأدمن (kerolesmored@gmail.com):
1. يسجل دخول بحساب جوجل
2. يتم إنشاء حسابه تلقائياً كـ Admin إذا كان أول مرة
3. يدخل لـ Admin Dashboard
4. يضيف مدرسين جدد بإدخال:
   - الاسم الكامل
   - البريد الإلكتروني (Gmail)
   - رقم الهاتف

#### للمدرسين:
1. الأدمن يضيف بيانات المدرس في النظام
2. المدرس يسجل دخول بحساب Google (نفس الإيميل المسجل)
3. النظام يربط حساب Google بحساب المدرس المسجل
4. يدخل لـ Teacher Dashboard

#### للطلاب:
- لم يتغير شيء
- يستخدمون QR Code أو Student Code للدخول

---

## الملفات المعدلة

### 1. Dependencies (`pubspec.yaml`)
```yaml
google_sign_in: ^6.2.2  # تمت الإضافة
```

### 2. Auth Data Source (`auth_remote_datasource.dart`)
**تم التعديل:**
- ✅ إضافة `signInWithGoogle()` - تسجيل دخول بجوجل
- ✅ إضافة `createTeacherAccountByAdmin()` - إضافة مدرس من الأدمن
- ✅ إضافة `isAdmin(email)` - التحقق من الأدمن
- ❌ حذف `signInWithEmail()` - تسجيل بإيميل وباسورد
- ❌ حذف `sendPasswordResetEmail()` - إعادة تعيين كلمة المرور
- ❌ حذف `createTeacherAccount()` - إنشاء حساب مدرس عادي

**الثوابت:**
```dart
static const String adminEmail = 'kerolesmored@gmail.com';
```

### 3. Auth Repository (`auth_repository_impl.dart`)
**تم التعديل:**
- ✅ إضافة `signInWithGoogle()`
- ✅ إضافة `createTeacherAccountByAdmin()`
- ✅ إضافة `isAdmin(email)`
- ❌ حذف `signInWithEmail()`
- ❌ حذف `sendPasswordResetEmail()`
- ❌ حذف `getLastEmail()` و `getRememberMe()`

### 4. Auth Cubit (`auth_cubit.dart`)
**تم التعديل:**
- ✅ إضافة `signInWithGoogle()`
- ✅ إضافة `createTeacherAccountByAdmin()`
- ✅ إضافة `isAdmin(email)`
- ❌ حذف `signInWithEmail()`
- ❌ حذف `sendPasswordResetEmail()`

### 5. Auth State (`auth_state.dart`)
**تم الإضافة:**
```dart
class AuthTeacherCreated extends AuthState {
  const AuthTeacherCreated();
}
```

### 6. Login Screen (`login_screen.dart`)
**تم إعادة كتابتها بالكامل:**
- زر واحد كبير: "تسجيل الدخول بحساب جوجل"
- أزرار للطلاب: QR Scanner و Student Code
- رسالة توضيحية للمعلمين والطلاب
- واجهة بسيطة وجميلة بالعربي

---

## الميزات الجديدة - Admin Feature

### 1. Admin Repository (`admin_repository.dart`)
**الوظائف:**
- `getAllTeachers()` - جلب كل المدرسين
- `getTeacherById(teacherId)` - جلب مدرس محدد
- `updateTeacherStatus(teacherId, isActive)` - تفعيل/تعطيل مدرس
- `deleteTeacher(teacherId)` - حذف مدرس (مع حماية من حذف الأدمن)

### 2. Admin Cubit (`admin_cubit.dart`)
**الحالات:**
- `AdminInitial`
- `AdminLoading`
- `AdminTeachersLoaded(teachers)`
- `AdminTeacherCreated`
- `AdminTeacherUpdated`
- `AdminTeacherDeleted`
- `AdminError(message)`

### 3. Admin Dashboard Screen (`admin_dashboard_screen.dart`)
**المميزات:**
- عرض إحصائيات المدرسين (إجمالي - نشط - غير نشط)
- قائمة بجميع المدرسين مع:
  - الاسم والإيميل
  - رقم الهاتف
  - حالة الحساب (نشط/غير نشط)
  - قائمة خيارات: تفعيل/تعطيل - حذف
- زر إضافة مدرس جديد (FAB)
- تسجيل خروج

### 4. Add Teacher Dialog (`add_teacher_dialog.dart`)
**الحقول:**
- الاسم الكامل (مطلوب، 3 أحرف على الأقل)
- البريد الإلكتروني Gmail (مطلوب، يُفضل @gmail.com)
- رقم الهاتف (مطلوب، 11 رقم)
- رسالة توضيحية: "سيتم إرسال دعوة للمدرس للدخول بحساب جوجل"

---

## Dependency Injection Updates (`injection.dart`)

**تمت الإضافة:**
```dart
// Admin Feature
getIt.registerLazySingleton<AdminRepository>(
  () => AdminRepositoryImpl(
    firestore: getIt(),
    authDataSource: getIt(),
  ),
);

getIt.registerFactory(
  () => AdminCubit(
    adminRepository: getIt(),
    authRepository: getIt(),
  ),
);
```

**تم التعديل:**
```dart
// Auth Feature
getIt.registerLazySingleton<AuthRemoteDataSource>(
  () => AuthRemoteDataSourceImpl(
    firebaseAuth: getIt(),
    firestore: getIt(),
    // GoogleSignIn will be instantiated internally
  ),
);
```

---

## Firebase Configuration Required

### Android Configuration (`android/app/build.gradle`)
تأكد من وجود:
```gradle
dependencies {
    implementation 'com.google.android.gms:play-services-auth:20.7.0'
}
```

### Firebase Console Setup
1. افتح Firebase Console
2. اذهب لـ Authentication → Sign-in Methods
3. فعّل Google Sign-In
4. أضف SHA-1 و SHA-256 fingerprints لـ Android app

**للحصول على SHA fingerprints:**
```bash
cd android
./gradlew signingReport
```

---

## Navigation Routes (يحتاج إضافة)

يجب إضافة route جديد في `app_router.dart`:

```dart
GoRoute(
  path: '/admin-dashboard',
  builder: (context, state) => const AdminDashboardScreen(),
),
```

---

## Testing Instructions

### 1. اختبار Admin Login:
```
1. فتح التطبيق
2. اضغط "تسجيل الدخول بحساب جوجل"
3. اختر حساب kerolesmored@gmail.com
4. يجب أن تدخل Admin Dashboard
```

### 2. اختبار إضافة مدرس:
```
1. من Admin Dashboard
2. اضغط زر "إضافة مدرس" (FAB)
3. أدخل البيانات:
   - الاسم: أحمد محمد
   - الإيميل: teacher@gmail.com
   - الهاتف: 01234567890
4. اضغط "إضافة المدرس"
5. يجب أن يظهر في القائمة
```

### 3. اختبار تسجيل دخول المدرس:
```
1. سجل خروج من Admin
2. اضغط "تسجيل الدخول بحساب جوجل"
3. اختر حساب teacher@gmail.com (المضاف من الأدمن)
4. يجب أن يدخل Teacher Dashboard
```

### 4. اختبار رفض دخول مدرس غير مسجل:
```
1. اضغط "تسجيل الدخول بحساب جوجل"
2. اختر حساب غير مسجل (مثل random@gmail.com)
3. يجب أن تظهر رسالة خطأ:
   "Access denied. Only admin can create accounts.
   Please contact admin to add you as a teacher."
```

---

## Security Features

### 1. Admin Email Hardcoded
```dart
static const String adminEmail = 'kerolesmored@gmail.com';
```
- الإيميل مكتوب في الكود
- لا يمكن تغييره إلا بتعديل الكود
- آمن ومضمون

### 2. Teacher Account Validation
```dart
// Check if email already exists
final existingUsers = await firestore
    .collection(FirebaseConstants.usersCollection)
    .where('email', isEqualTo: email.toLowerCase())
    .limit(1)
    .get();

if (existingUsers.docs.isNotEmpty) {
  throw const AuthException('Email already registered');
}
```

### 3. Admin Verification
```dart
// Verify the creator is admin
final adminUser = UserModel.fromFirestore(adminDoc);
final isAdminUser = await isAdmin(adminUser.email);

if (adminUser.role != UserRole.admin && !isAdminUser) {
  throw const AuthException('Only admin can create teacher accounts');
}
```

### 4. Delete Protection
```dart
// Verify teacher is not admin
if (user.role == UserRole.admin || isAdminUser) {
  return (failure: const ServerFailure('Cannot delete admin account'));
}
```

---

## Known Issues & TODOs

### ⚠️ Issues to Fix:
1. ~~`forgot_password_screen.dart` - يستخدم `sendPasswordResetEmail()` المحذوفة~~
   - **الحل**: احذف الملف أو عطله - غير مطلوب مع Google Auth
   
2. ~~`login_form.dart` - يستخدم `signInWithEmail()` المحذوفة~~
   - **الحل**: احذف الملف - تم استبداله بـ Google button في `login_screen.dart`

3. ~~`register_form.dart` - يستخدم `createTeacherAccount()` المحذوفة~~
   - **الحل**: احذف الملف - المدرسين يُضافون من الأدمن فقط

4. **Navigation Route** - `/admin-dashboard` غير موجود
   - **الحل**: أضفه في `app_router.dart`

5. **Firebase Configuration** - Google Sign-In غير مفعل
   - **الحل**: فعّله في Firebase Console + أضف SHA fingerprints

### ✅ Completed:
- ✅ Google Sign-In integration
- ✅ Admin authentication system
- ✅ Teacher management (CRUD)
- ✅ Admin dashboard UI
- ✅ Login screen redesign
- ✅ Dependency injection setup

---

## Error Messages (Arabic)

```dart
// Admin access denied
'Access denied. Only admin can create accounts.\nPlease contact admin to add you as a teacher.'

// Account already exists
'Email already registered'

// Only admin can create teachers
'Only admin can create teacher accounts'

// Cannot delete admin
'Cannot delete admin account'

// Account inactive
'Account is inactive. Please contact support.'

// Google sign-in cancelled
'Google sign-in cancelled'
```

---

## Production Checklist

قبل النشر للـ Production:

- [ ] تفعيل Google Sign-In في Firebase Console
- [ ] إضافة SHA-1 و SHA-256 لـ Android
- [ ] إضافة OAuth Client ID لـ iOS
- [ ] اختبار تسجيل دخول الأدمن
- [ ] اختبار إضافة مدرس
- [ ] اختبار تسجيل دخول المدرس
- [ ] اختبار رفض دخول حسابات غير مسجلة
- [ ] حذف أو تعطيل `forgot_password_screen.dart`
- [ ] حذف أو تعطيل `login_form.dart`
- [ ] حذف أو تعطيل `register_form.dart`
- [ ] إضافة `/admin-dashboard` route
- [ ] اختبار تفعيل/تعطيل المدرسين
- [ ] اختبار حذف المدرسين
- [ ] التأكد من حماية حذف الأدمن

---

## Contact & Support

للأسئلة أو المشاكل، تواصل مع:
- Admin Email: kerolesmored@gmail.com
