# Attendance Module - Isar Setup Guide

## 🔧 Required: Generate Isar Files

The attendance module uses Isar for offline-first functionality. Before running the app, you **MUST** generate the Isar schema files.

---

## 📝 Step 1: Run Code Generation

```bash
# From project root
flutter pub run build_runner build --delete-conflicting-outputs
```

This will generate:
- `attendance_session_model.g.dart`
- `attendance_record_model.g.dart`

---

## 📁 Expected Files

After running the command, you should see:
```
lib/features/attendance/data/models/
├── attendance_session_model.dart
├── attendance_session_model.g.dart  ← GENERATED
├── attendance_record_model.dart
└── attendance_record_model.g.dart   ← GENERATED
```

---

## 🔍 Verification

Check that the generated files contain Isar collection schemas similar to:

```dart
// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attendance_session_model.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// ... Isar schema code ...
```

---

## ⚠️ Important Notes

1. **Run this BEFORE first app launch**
2. **Re-run after modifying Isar models**
3. **Commit generated files to Git**
4. **Do NOT edit `.g.dart` files manually**

---

## 🐛 Troubleshooting

### Issue: Build runner fails

**Solution:**
```bash
flutter clean
flutter pub get
flutter pub run build_runner clean
flutter pub run build_runner build --delete-conflicting-outputs
```

### Issue: Isar errors at runtime

**Solution:** Make sure `IsarService` is initialized in `main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Isar BEFORE setupInjection
  final isar = await IsarService.initialize();
  
  await setupInjection();
  runApp(const MyApp());
}
```

---

## 📚 Related Files

- `lib/core/services/isar_service.dart` - Isar initialization
- `lib/core/di/injection.dart` - Dependency injection setup

---

**Status:** Setup Required  
**Priority:** High  
**Action:** Run build_runner now
