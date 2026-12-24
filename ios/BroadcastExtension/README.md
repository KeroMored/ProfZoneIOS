# مشاركة الشاشة على الآيفون — خطوات Xcode (مرة واحدة بس)

كل الملفات جاهزة في الفولدر ده. اللي فاضل هو إضافة target للإكستنشن في Xcode،
وما اتعملش من هنا عن قصد: تعديل `project.pbxproj` بإيد من غير Xcode احتمال
كبير إنه يكسر البيلد.

**المعرّفات المتفق عليها (لو غيّرتها غيّرها في كل حتة):**
- Bundle ID للإكستنشن: `com.mored.profzone.BroadcastExtension`
- App Group: `group.com.mored.profzone`

الملفات اللي في الفولدر ده: `SampleHandler.swift`, `SampleUploader.swift`,
`SocketConnection.swift`, `DarwinNotificationCenter.swift`, `Atomic.swift`,
`Info.plist`, `BroadcastExtension.entitlements`.
والملف `ios/Runner/Runner.entitlements` فيه نفس الـ App Group للتطبيق الأساسي،
و`ios/Runner/Info.plist` فيه `RTCScreenSharingExtension` و`RTCAppGroupIdentifier`.

---

## الخطوات

1. افتح **`ios/Runner.xcworkspace`** (مش `.xcodeproj`).

2. **File → New → Target… → iOS → Broadcast Upload Extension → Next**
   - Product Name: `BroadcastExtension`
   - Language: Swift
   - Team: نفس التيم بتاع Runner
   - **Finish**، ولو سأل "Activate scheme?" اختار **Cancel** (مش عايزين نغيّر scheme الـ Runner).

3. Xcode هيعمل جروب اسمه `BroadcastExtension` وفيه `SampleHandler.swift` و`Info.plist` بتوعه.
   - امسح `SampleHandler.swift` اللي عمله Xcode (Delete → Move to Trash).
   - كليك يمين على الجروب → **Add Files to "Runner"…** → اختار الخمس ملفات `.swift` من
     `ios/BroadcastExtension/` (من غير `Info.plist`) → **Create groups**،
     و**Target Membership**: علّم `BroadcastExtension` بس (مش Runner).

4. اختار target **BroadcastExtension** → تبويب **General**:
   - **Bundle Identifier**: `com.mored.profzone.BroadcastExtension`
   - **Deployment Target**: `13.0`
   - **Version** و**Build**: نفس أرقام Runner.

5. وانت لسه في **BroadcastExtension** → تبويب **Build Settings** (دوّر في البحث):
   - **Info.plist File** = `BroadcastExtension/Info.plist`
   - **Generate Info.plist File** = `No`
   - **Swift Language Version** = `Swift 5`

6. **BroadcastExtension → Signing & Capabilities**:
   - **Team**: نفس تيم Runner
   - **+ Capability → App Groups** → ضيف `group.com.mored.profzone`
     (لو مش موجود في القايمة، اعمله من Apple Developer → Identifiers → App Groups الأول).

7. **Runner → Signing & Capabilities**:
   - **+ Capability → App Groups** → ضيف نفس `group.com.mored.profzone`
   - لو Xcode عمل ملف `Runner.entitlements` جديد، سيبه هو؛ المهم الـ App Group يكون مظبوط.

8. **Runner → Build Phases**: اتأكد إن فيه **Embed Foundation Extensions** (أو Embed App Extensions)
   وفيه `BroadcastExtension.appex` واختيار **Embed & Sign**. Xcode بيضيفها تلقائيًا لما تعمل الـ target.

9. ابنِ على **آيفون حقيقي** (الإكستنشن مش بيشتغل على المحاكي):
   `flutter build ios` أو Run من Xcode.

## الاستخدام في التطبيق

المدرس يدوس **شير سكرين** → يفتح **مركز التحكم** → يضغط مطوّل على زرار التسجيل
→ يختار **ProfZone** → **بدء البث**. بعدها يفتح الـ PDF من أي تطبيق تاني والشاشة بتتشير.

## لو ظهرت رسالة "مشاركة الشاشة ما اشتغلتش"

- اتأكد إن الـ Bundle ID للإكستنشن بالحرف: `com.mored.profzone.BroadcastExtension`
- اتأكد إن الـ App Group `group.com.mored.profzone` مضاف على **الاتنين** (Runner و BroadcastExtension)
- اتأكد إن `ios/Runner/Info.plist` فيه `RTCScreenSharingExtension` بنفس الـ Bundle ID
- الرسالة اللي بتظهر في الديالوج فيها نص الإيرور الأصلي — ابعته.
