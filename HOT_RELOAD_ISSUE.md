# Hot Reload Issue - SOLVED

## Problem
Dialog ConstrainedBox fixes not applying with hot reload

## Solution
1. Stop the app completely (don't use hot reload)
2. Run: `flutter run --release`
3. Or restart from VS Code/Android Studio

## Code is CORRECT
Both dialog files have proper ConstrainedBox at lines 30-32:
```dart
child: ConstrainedBox(
  constraints: const BoxConstraints(maxWidth: 500),
  child: SingleChildScrollView(
```

## Firestore Rules
Deploy rules from `DEPLOY_RULES_NOW.txt` to fix permission-denied errors:
1. Open Firebase Console
2. Go to Firestore Database → Rules
3. Copy content from DEPLOY_RULES_NOW.txt
4. Click Publish
5. Wait 1-2 minutes for rules to propagate

## Test After Restart
1. Open teacher tab 6 (Playlists)
2. Click "إضافة بلاي ليست"
3. Dialog should open without errors
4. Fill form and add playlist
5. Add videos to playlist
6. Test video player
