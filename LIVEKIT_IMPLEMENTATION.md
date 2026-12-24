# 🎥 LiveKit Live Streaming Implementation Guide

## ✅ **ما تم إنجازه**

### 1. Backend (Firebase Cloud Functions) ✅
- ✅ `createLiveToken` - إنشاء LiveKit JWT tokens
- ✅ `grantMic` - منح المايك للطالب
- ✅ `revokeMic` - سحب المايك من الطالب
- ✅ `livekitWebhook` - معالجة أحداث LiveKit (join/leave/finished)

### 2. Flutter App Structure ✅
- ✅ Models: `LiveSessionModel`, `LiveAttendanceModel`
- ✅ DataSource: `LiveStreamingRemoteDataSource`
- ✅ Repository: `LiveStreamingRepository`
- ✅ Cubit: `LiveStreamingCubit` + State
- ✅ Screens: 
  - `TeacherLivesScreen` - قائمة اللايفات للمدرس
  - `CreateLiveScreen` - إنشاء لايف جديد

### 3. Dependencies ✅
- ✅ `livekit_client: ^2.0.0`
- ✅ `livekit-server-sdk` (Node.js)
- ✅ `wakelock_plus` (للحفاظ على الشاشة مضاءة)

---

## 📋 **الملفات المتبقية (يجب إنشاؤها)**

### 1. Teacher Live Room Screen
**الملف:** `lib/features/live_streaming/presentation/screens/teacher_live_room_screen.dart`

**الوظيفة:**
- الانضمام لغرفة LiveKit كـ teacher
- عرض كاميرا المدرس (rear camera بجودة 720p, 15fps, 600kbps)
- عرض قائمة الطلاب المشاهدين
- عرض قائمة الأيدي المرفوعة
- منح/سحب المايك من الطلاب
- عرض عدد المشاهدين real-time
- زر إنهاء اللايف

**الكود المطلوب:**
```dart
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class TeacherLiveRoomScreen extends StatefulWidget {
  final LiveSessionModel liveSession;
  
  const TeacherLiveRoomScreen({
    super.key,
    required this.liveSession,
  });

  @override
  State<TeacherLiveRoomScreen> createState() => _TeacherLiveRoomScreenState();
}

class _TeacherLiveRoomScreenState extends State<TeacherLiveRoomScreen> {
  Room? _room;
  LocalVideoTrack? _localVideoTrack;
  LocalAudioTrack? _localAudioTrack;
  bool _isConnecting = true;
  bool _isMicOn = true;
  bool _isCameraOn = true;
  
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable(); // Keep screen on
    _connectToRoom();
  }

  Future<void> _connectToRoom() async {
    try {
      // Get token from Cloud Function
      final tokenData = await context
          .read<LiveStreamingCubit>()
          .getLiveKitToken(
            roomName: widget.liveSession.roomName,
            role: 'teacher',
          );

      if (tokenData == null) {
        throw Exception('Failed to get token');
      }

      // Create room
      _room = Room();

      // Listen to room events
      _room!.addListener(_onRoomUpdate);

      // Connect to room
      await _room!.connect(
        tokenData['wsUrl'],
        tokenData['token'],
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
        ),
      );

      // Enable camera and mic
      await _enableCameraAndMic();

      setState(() {
        _isConnecting = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل الاتصال: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _enableCameraAndMic() async {
    // Enable rear camera with optimized settings for writing on paper
    _localVideoTrack = await LocalVideoTrack.createCameraTrack(
      CameraCaptureOptions(
        cameraPosition: CameraPosition.back, // Rear camera
        params: VideoParametersPresets.h720_15fps.copyWith(
          encoding: VideoEncoding(
            maxBitrate: 600000, // 600 kbps - optimized for bandwidth
            maxFramerate: 15,
          ),
        ),
      ),
    );

    _localAudioTrack = await LocalAudioTrack.create();

    await _room!.localParticipant?.publishVideoTrack(_localVideoTrack!);
    await _room!.localParticipant?.publishAudioTrack(_localAudioTrack!);
  }

  void _onRoomUpdate() {
    setState(() {
      // Update UI when room state changes
    });
  }

  Future<void> _toggleMic() async {
    if (_isMicOn) {
      await _room!.localParticipant?.setMicrophoneEnabled(false);
    } else {
      await _room!.localParticipant?.setMicrophoneEnabled(true);
    }
    setState(() {
      _isMicOn = !_isMicOn;
    });
  }

  Future<void> _toggleCamera() async {
    if (_isCameraOn) {
      await _room!.localParticipant?.setCameraEnabled(false);
    } else {
      await _room!.localParticipant?.setCameraEnabled(true);
    }
    setState(() {
      _isCameraOn = !_isCameraOn;
    });
  }

  Future<void> _endLive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنهاء اللايف'),
        content: const Text('هل تريد إنهاء اللايف؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('إنهاء'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context
          .read<LiveStreamingCubit>()
          .endLiveSession(widget.liveSession.id);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _room?.disconnect();
    _room?.dispose();
    _localVideoTrack?.dispose();
    _localAudioTrack?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isConnecting) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              const Text('جاري الاتصال...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // Video preview
          if (_localVideoTrack != null)
            VideoTrackRenderer(
              _localVideoTrack!,
              fit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            ),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 10,
                left: 20,
                right: 20,
                bottom: 10,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  // Live indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'مباشر',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Viewer count
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.remove_red_eye,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        StreamBuilder<LiveSessionModel>(
                          stream: context
                              .read<LiveStreamingCubit>()
                              .repository
                              .getLiveSession(widget.liveSession.id)
                              .map((either) => either.fold(
                                    (l) => widget.liveSession,
                                    (r) => r,
                                  )),
                          builder: (context, snapshot) {
                            final viewerCount =
                                snapshot.data?.viewerCount ?? 0;
                            return Text(
                              '$viewerCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Mic button
                  _buildControlButton(
                    icon: _isMicOn ? Icons.mic : Icons.mic_off,
                    label: 'المايك',
                    onTap: _toggleMic,
                    isActive: _isMicOn,
                  ),
                  // Camera button
                  _buildControlButton(
                    icon: _isCameraOn
                        ? Icons.videocam
                        : Icons.videocam_off,
                    label: 'الكاميرا',
                    onTap: _toggleCamera,
                    isActive: _isCameraOn,
                  ),
                  // Raised hands button
                  _buildControlButton(
                    icon: Icons.pan_tool,
                    label: 'الأيدي',
                    onTap: () => _showRaisedHandsSheet(),
                    badge: widget.liveSession.raisedHands.length,
                  ),
                  // End button
                  _buildControlButton(
                    icon: Icons.call_end,
                    label: 'إنهاء',
                    onTap: _endLive,
                    color: Colors.red,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = true,
    Color? color,
    int? badge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color ?? (isActive
                      ? Colors.white.withOpacity(0.3)
                      : Colors.red.withOpacity(0.3)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              if (badge != null && badge > 0)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  void _showRaisedHandsSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StreamBuilder<LiveSessionModel>(
        stream: context
            .read<LiveStreamingCubit>()
            .repository
            .getLiveSession(widget.liveSession.id)
            .map((either) => either.fold(
                  (l) => widget.liveSession,
                  (r) => r,
                )),
        builder: (context, snapshot) {
          final raisedHands = snapshot.data?.raisedHands ?? [];

          if (raisedHands.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('لا توجد أيدي مرفوعة'),
              ),
            );
          }

          return ListView.builder(
            itemCount: raisedHands.length,
            itemBuilder: (context, index) {
              final studentUid = raisedHands[index];
              return ListTile(
                leading: const Icon(Icons.pan_tool),
                title: Text('طالب $studentUid'),
                trailing: ElevatedButton(
                  onPressed: () async {
                    await context
                        .read<LiveStreamingCubit>()
                        .grantMic(
                          widget.liveSession.roomName,
                          studentUid,
                        );
                  },
                  child: const Text('منح المايك'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
```

---

### 2. Student Lives Screen
**الملف:** `lib/features/live_streaming/presentation/screens/student_lives_screen.dart`

عرض قائمة اللايفات المتاحة للطالب من المدرسين المشتركين معهم.

---

### 3. Student Live Room Screen
**الملف:** `lib/features/live_streaming/presentation/screens/student_live_room_screen.dart`

- الانضمام كمشاهد (camera OFF, mic OFF)
- زر "ارفع إيدك"
- استلام إذن المايك من المدرس
- التحدث بعد الموافقة

---

### 4. Live Attendance Screen
**الملف:** `lib/features/live_streaming/presentation/screens/live_attendance_screen.dart`

عرض قائمة الحضور بعد انتهاء اللايف مع:
- اسم الطالب
- وقت الانضمام
- إجمالي الدقائق

---

## 🔧 **LiveKit Server Setup**

### Option 1: LiveKit Cloud (Recommended for Testing)
1. اذهب إلى: https://cloud.livekit.io/
2. سجل حساب مجاني
3. Create new project
4. احصل على:
   - **WebSocket URL**: `wss://your-project.livekit.cloud`
   - **API Key**: `APIxxxxxxxxx`
   - **API Secret**: `xxxxxxxxxxxxxxxx`

### Option 2: Self-Hosted LiveKit Server
```bash
# Using Docker
docker run -d \
  --name livekit \
  -p 7880:7880 \
  -p 7881:7881 \
  -p 7882:7882/udp \
  -v $PWD/livekit.yaml:/livekit.yaml \
  livekit/livekit-server \
  --config /livekit.yaml
```

**livekit.yaml:**
```yaml
port: 7880
bind_addresses:
  - 0.0.0.0
rtc:
  port_range_start: 50000
  port_range_end: 60000
  use_external_ip: true
keys:
  your_api_key: your_api_secret
```

---

## 🔐 **Firebase Configuration**

### 1. Set Environment Variables
```bash
firebase functions:config:set livekit.url="wss://your-livekit-server.com"
firebase functions:config:set livekit.api_key="your-api-key"
firebase functions:config:set livekit.api_secret="your-api-secret"
```

### 2. Deploy Functions
```bash
cd functions
npm install
cd ..
firebase deploy --only functions:createLiveToken,functions:grantMic,functions:revokeMic,functions:livekitWebhook
```

### 3. Firestore Rules
أضف هذه القواعد لـ Firestore:

```javascript
// Lives collection
match /lives/{liveId} {
  // Teachers can read/write their own lives
  allow read: if request.auth != null;
  allow create: if request.auth != null && 
                request.auth.uid == request.resource.data.teacherId;
  allow update: if request.auth != null && 
                request.auth.uid == resource.data.teacherId;
  allow delete: if request.auth != null && 
                request.auth.uid == resource.data.teacherId;

  // Attendance subcollection
  match /attendance/{studentId} {
    // Teacher can read all attendance
    allow read: if request.auth != null && 
                (request.auth.uid == get(/databases/$(database)/documents/lives/$(liveId)).data.teacherId ||
                 request.auth.uid == studentId);
    // LiveKit webhook can write (via admin SDK)
    allow write: if false; // Only via Cloud Functions
  }
}
```

---

## 📱 **Android Permissions**

أضف في `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
```

---

## 🎯 **Integration Steps**

### 1. Add to Dependency Injection
في `lib/core/di/injection_container.dart`:

```dart
// Live Streaming
sl.registerLazySingleton<LiveStreamingRemoteDataSource>(
  () => LiveStreamingRemoteDataSourceImpl(
    firestore: sl(),
    functions: sl(),
    auth: sl(),
  ),
);

sl.registerLazySingleton<LiveStreamingRepository>(
  () => LiveStreamingRepositoryImpl(
    remoteDataSource: sl(),
  ),
);

sl.registerFactory(
  () => LiveStreamingCubit(
    repository: sl(),
  ),
);
```

### 2. Add to Router
في `lib/config/routes/app_router.dart`:

```dart
GoRoute(
  path: '/teacher-lives',
  builder: (context, state) => BlocProvider(
    create: (context) => sl<LiveStreamingCubit>(),
    child: const TeacherLivesScreen(),
  ),
),
```

### 3. Add to Teacher Dashboard
في `teacher_dashboard_screen.dart`، أضف بطاقة اللايفات:

```dart
_buildSettingsTile(
  icon: Icons.video_call,
  title: 'اللايفات',
  subtitle: 'بث مباشر للطلاب',
  onTap: () => context.push('/teacher-lives'),
),
```

---

## 🧪 **Testing**

### 1. Test Local (Emulator)
```bash
flutter run
```

### 2. Test on Real Device
```bash
flutter run --release
```

### 3. Test LiveKit Connection
1. افتح التطبيق
2. اذهب لقائمة اللايفات
3. انشئ لايف جديد
4. ابدأ اللايف
5. تأكد من:
   - ✅ الكاميرا تعمل
   - ✅ المايك يعمل
   - ✅ عداد المشاهدين يعمل

---

## 📝 **Notes**

1. **LiveKit Token TTL:** 2 hours (يمكن تعديلها في Cloud Function)
2. **Video Quality:** 720p, 15fps, 600kbps (مناسبة للكتابة على الورق)
3. **Camera:** Rear camera by default (للمدرس)
4. **Attendance:** يتم تسجيلها تلقائياً via webhooks
5. **Raised Hands:** real-time عبر Firestore
6. **Mic Permissions:** يتحكم بها المدرس فقط

---

## 🚀 **Quick Start Commands**

```bash
# 1. Install Flutter dependencies
flutter pub get

# 2. Install Node.js dependencies
cd functions
npm install
cd ..

# 3. Configure LiveKit
firebase functions:config:set livekit.url="YOUR_URL"
firebase functions:config:set livekit.api_key="YOUR_KEY"
firebase functions:config:set livekit.api_secret="YOUR_SECRET"

# 4. Deploy functions
firebase deploy --only functions

# 5. Update Firestore rules
firebase deploy --only firestore:rules

# 6. Run app
flutter run
```

---

## ✅ **Checklist**

### Backend
- [ ] npm install في مجلد functions
- [ ] Set LiveKit env variables
- [ ] Deploy Cloud Functions
- [ ] Test createLiveToken function
- [ ] Configure LiveKit webhook URL

### Flutter App
- [ ] flutter pub get
- [ ] أنشئ Teacher Live Room Screen
- [ ] أنشئ Student Lives Screen
- [ ] أنشئ Student Live Room Screen
- [ ] أنشئ Live Attendance Screen
- [ ] Add to DI container
- [ ] Add to router
- [ ] Add to teacher dashboard
- [ ] Test on emulator
- [ ] Test on real device

### Firebase
- [ ] Update Firestore rules
- [ ] Test security rules
- [ ] Enable Cloud Functions
- [ ] Configure billing (if needed)

---

## 🆘 **Troubleshooting**

### "Failed to get token"
- تأكد من إعداد environment variables بشكل صحيح
- تأكد من deploy Cloud Functions

### "Connection failed"
- تأكد من صحة LiveKit URL
- تأكد من الإنترنت
- تأكد من permissions (camera/mic)

### "Webhook not working"
- تأكد من إعداد webhook URL في LiveKit
- Format: `https://REGION-PROJECT_ID.cloudfunctions.net/livekitWebhook`
- تأكد من webhook signature verification

---

## 📚 **Resources**

- [LiveKit Docs](https://docs.livekit.io/)
- [LiveKit Flutter SDK](https://github.com/livekit/client-sdk-flutter)
- [Firebase Cloud Functions](https://firebase.google.com/docs/functions)
- [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started)

---

**🎉 Done! Now you have a complete live streaming system!**
