# Requirements Document

## Introduction

نظام إشعارات Firebase للسماح للمدرسين بإرسال إشعارات للطلاب في تطبيق ProfZone. يستخدم النظام Firebase Cloud Messaging (FCM) مع نظام Topic-based للإرسال الجماعي والمستهدف. يدعم النظام إرسال الإشعارات لجميع الطلاب أو لطلاب مدرس معين فقط، مع عرض الإشعارات بتنسيق قابل للتوسيع (BigTextStyle) يسمح بقراءة النص الكامل بدون فتح التطبيق.

## Glossary

- **FCM_Service**: خدمة Firebase Cloud Messaging المسؤولة عن إدارة الإشعارات
- **Device_Token**: الرمز الفريد لكل جهاز المستخدم لاستقبال الإشعارات
- **Topic**: قناة اشتراك في FCM تسمح بإرسال الإشعارات لمجموعة من المستخدمين
- **All_Students_Topic**: Topic بقيمة "all_students" يشترك فيه جميع الطلاب
- **Teacher_Topic**: Topic بقيمة "teacher_{teacherId}" يشترك فيه طلاب المدرس المحدد
- **Auth_Service**: خدمة المصادقة المسؤولة عن تسجيل الدخول والخروج
- **User_Model**: نموذج البيانات الذي يمثل المستخدم في النظام
- **Notification_Sender**: مكون إرسال الإشعارات من واجهة المدرس
- **Notification_Handler**: مكون معالجة واستقبال الإشعارات في التطبيق
- **BigTextStyle_Notification**: إشعار قابل للتوسيع يعرض النص الكامل عند النقر دون فتح التطبيق
- **Send_Notification_Screen**: شاشة إرسال الإشعارات للمدرسين
- **Settings_Screen**: شاشة الإعدادات التي تحتوي على زر إرسال الإشعارات

## Requirements

### Requirement 1: Device Token Management

**User Story:** كمستخدم (مدرس أو طالب)، أريد أن يتم حفظ رمز جهازي تلقائياً عند تسجيل الدخول، حتى أتمكن من استقبال الإشعارات على جهازي.

#### Acceptance Criteria

1. WHEN أي مستخدم (مدرس أو طالب أو مسؤول) يسجل دخول للتطبيق، THE FCM_Service SHALL حفظ Device_Token الخاص بالجهاز في حقل fcmToken في User_Model
2. WHEN المستخدم يفتح التطبيق وهو مسجل دخول بالفعل، THE FCM_Service SHALL التحقق من Device_Token وتحديثه في Firestore إذا تغير
3. THE User_Model SHALL يحتوي على حقل fcmToken من نوع String nullable لتخزين الرمز
4. WHEN FCM_Service يفشل في الحصول على Device_Token، THE FCM_Service SHALL تسجيل خطأ وعدم إيقاف عملية تسجيل الدخول
5. WHEN المستخدم يسجل خروج من التطبيق، THE FCM_Service SHALL حذف Device_Token من Firestore بتعيينه null

### Requirement 2: Topic Subscription for Students

**User Story:** كطالب، أريد الاشتراك تلقائياً في قنوات الإشعارات المناسبة، حتى أتلقى إشعارات من مدرسي أو الإشعارات العامة.

#### Acceptance Criteria

1. WHEN طالب يسجل دخول للتطبيق، THE FCM_Service SHALL الاشتراك في All_Students_Topic
2. WHEN طالب يتم ربطه بمدرس من خلال دالة linkStudentToTeacher، THE FCM_Service SHALL الاشتراك في Teacher_Topic الخاص بهذا المدرس
3. WHEN طالب يتم فك ربطه من مدرس من خلال دالة unlinkStudentFromTeacher، THE FCM_Service SHALL إلغاء الاشتراك من Teacher_Topic الخاص بهذا المدرس
4. WHEN طالب يسجل خروج من التطبيق، THE FCM_Service SHALL إلغاء الاشتراك من جميع Topics المشترك فيها
5. IF الاشتراك في Topic يفشل، THEN THE FCM_Service SHALL تسجيل الخطأ والمحاولة مرة أخرى عند فتح التطبيق التالي

### Requirement 3: Topic Subscription for Teachers

**User Story:** كمدرس، أريد ألا يتم اشتراكي في قنوات الطلاب، حتى لا أتلقى إشعارات غير مخصصة لي.

#### Acceptance Criteria

1. WHEN مدرس يسجل دخول للتطبيق، THE FCM_Service SHALL عدم الاشتراك في All_Students_Topic
2. WHEN مدرس يسجل دخول للتطبيق، THE FCM_Service SHALL عدم الاشتراك في أي Teacher_Topic
3. THE FCM_Service SHALL التحقق من دور المستخدم قبل الاشتراك في أي Topic

### Requirement 4: Send Notification UI Access

**User Story:** كمدرس، أريد الوصول إلى شاشة إرسال الإشعارات من إعدادات التطبيق، حتى أتمكن من إرسال رسائل لطلابي بسهولة.

#### Acceptance Criteria

1. WHILE المستخدم الحالي له دور مدرس، THE Settings_Screen SHALL عرض زر "إرسال إشعار" في قسم الإشعارات
2. WHEN المستخدم ليس مدرساً، THE Settings_Screen SHALL إخفاء زر "إرسال إشعار"
3. WHEN المدرس ينقر على زر "إرسال إشعار"، THE Settings_Screen SHALL الانتقال إلى Send_Notification_Screen
4. THE زر "إرسال إشعار" SHALL يظهر بعد زر "إعدادات الإشعارات" في Settings_Screen

### Requirement 5: Send Notification Interface

**User Story:** كمدرس، أريد واجهة بسيطة لإرسال الإشعارات، حتى أتمكن من اختيار الجمهور المستهدف وكتابة الرسالة بسهولة.

#### Acceptance Criteria

1. THE Send_Notification_Screen SHALL عرض خيارين للاختيار: "لكل الطلبة" و "لطلابي فقط"
2. THE Send_Notification_Screen SHALL عرض حقل نصي متعدد الأسطر لإدخال محتوى الإشعار
3. THE Send_Notification_Screen SHALL عرض زر "إرسال" لتأكيد إرسال الإشعار
4. WHEN المدرس لم يختر جمهور مستهدف، THE Send_Notification_Screen SHALL تعطيل زر "إرسال"
5. WHEN حقل محتوى الإشعار فارغ، THE Send_Notification_Screen SHALL تعطيل زر "إرسال"
6. WHEN المدرس يكتب أكثر من 500 حرف، THE Send_Notification_Screen SHALL عرض رسالة تحذير "الحد الأقصى 500 حرف"
7. THE Send_Notification_Screen SHALL عرض عداد أحرف يوضح عدد الأحرف المتبقية

### Requirement 6: Notification Sending Logic

**User Story:** كمدرس، أريد إرسال الإشعارات للجمهور المستهدف بنجاح، حتى يتلقى الطلاب رسائلي في الوقت المناسب.

#### Acceptance Criteria

1. WHEN المدرس يختار "لكل الطلبة" ويرسل الإشعار، THE Notification_Sender SHALL إرسال الإشعار إلى All_Students_Topic
2. WHEN المدرس يختار "لطلابي فقط" ويرسل الإشعار، THE Notification_Sender SHALL إرسال الإشعار إلى Teacher_Topic الخاص بالمدرس
3. THE الإشعار المرسل SHALL يحتوي على اسم المدرس في البيانات
4. THE الإشعار المرسل SHALL يحتوي على محتوى الرسالة التي كتبها المدرس
5. THE الإشعار المرسل SHALL يحتوي على اسم التطبيق "ProfZone" في العنوان
6. WHEN عملية الإرسال تبدأ، THE Send_Notification_Screen SHALL عرض مؤشر تحميل
7. IF عملية الإرسال تفشل، THEN THE Send_Notification_Screen SHALL عرض رسالة خطأ بالعربية "فشل إرسال الإشعار. يرجى المحاولة مرة أخرى"
8. WHEN عملية الإرسال تنجح، THE Send_Notification_Screen SHALL عرض رسالة نجاح "تم إرسال الإشعار بنجاح" والرجوع إلى Settings_Screen

### Requirement 7: Notification Format and Display

**User Story:** كطالب، أريد أن أتلقى إشعارات واضحة وقابلة للقراءة بالكامل، حتى أفهم الرسالة بدون الحاجة لفتح التطبيق.

#### Acceptance Criteria

1. THE Notification_Handler SHALL عرض الإشعارات بتنسيق BigTextStyle_Notification
2. THE الإشعار المستقبل SHALL يعرض اسم التطبيق "ProfZone" كعنوان رئيسي
3. THE الإشعار المستقبل SHALL يعرض اسم المدرس المرسل كعنوان فرعي
4. THE الإشعار المستقبل SHALL يعرض محتوى الرسالة في جسم الإشعار
5. THE الإشعار المستقبل SHALL يعرض أيقونة التطبيق كـ small icon
6. WHEN الطالب ينقر على الإشعار المطوي، THE الإشعار SHALL يتوسع ويعرض النص الكامل
7. WHEN الطالب ينقر مرة أخرى على الإشعار الموسع، THE الإشعار SHALL يطوى ويعرض النص المختصر

### Requirement 8: Foreground Notification Handling

**User Story:** كمستخدم، أريد رؤية الإشعارات حتى عندما يكون التطبيق مفتوحاً، حتى لا تفوتني أي رسائل مهمة.

#### Acceptance Criteria

1. WHEN التطبيق يكون مفتوحاً (foreground) ويصل إشعار جديد، THE Notification_Handler SHALL عرض الإشعار في system notification tray
2. WHEN التطبيق يكون مفتوحاً ويصل إشعار جديد، THE Notification_Handler SHALL عرض snackbar داخل التطبيق بمحتوى الإشعار
3. THE snackbar المعروض SHALL يحتوي على اسم المدرس ومختصر الرسالة
4. THE snackbar SHALL يختفي تلقائياً بعد 5 ثواني
5. WHEN المستخدم ينقر على snackbar، THE التطبيق SHALL إغلاق snackbar

### Requirement 9: Background Notification Handling

**User Story:** كمستخدم، أريد استقبال الإشعارات حتى عندما يكون التطبيق مغلقاً، حتى أبقى على اطلاع دائم.

#### Acceptance Criteria

1. WHEN التطبيق يكون مغلقاً (background أو terminated) ويصل إشعار جديد، THE Notification_Handler SHALL عرض الإشعار في system notification tray
2. THE الإشعار المعروض في background SHALL يكون بنفس تنسيق الإشعارات في foreground
3. WHEN المستخدم ينقر على الإشعار في notification tray، THE التطبيق SHALL يفتح التطبيق
4. THE التطبيق SHALL يفتح على الشاشة الرئيسية عند النقر على الإشعار

### Requirement 10: Notification Permissions

**User Story:** كمستخدم، أريد أن يطلب التطبيق إذني لإرسال الإشعارات، حتى أتحكم في تلقي الإشعارات.

#### Acceptance Criteria

1. WHEN المستخدم يفتح التطبيق لأول مرة، THE FCM_Service SHALL طلب إذن الإشعارات من المستخدم
2. WHEN المستخدم يوافق على إذن الإشعارات، THE FCM_Service SHALL حفظ Device_Token والاشتراك في Topics المناسبة
3. IF المستخدم يرفض إذن الإشعارات، THEN THE FCM_Service SHALL تسجيل الرفض وعدم حفظ Device_Token
4. WHEN المستخدم يرفض إذن الإشعارات، THE التطبيق SHALL الاستمرار في العمل بشكل طبيعي بدون ميزة الإشعارات

### Requirement 11: Error Handling and Logging

**User Story:** كمطور، أريد تسجيل جميع أخطاء نظام الإشعارات، حتى أتمكن من تتبع المشاكل وحلها بسرعة.

#### Acceptance Criteria

1. WHEN أي خطأ يحدث في FCM_Service، THE FCM_Service SHALL تسجيل الخطأ باستخدام AppLogger
2. WHEN عملية الاشتراك في Topic تفشل، THE FCM_Service SHALL تسجيل teacherId و studentId و topic name
3. WHEN عملية إرسال الإشعار تفشل، THE Notification_Sender SHALL تسجيل teacherId و target topic و error message
4. WHEN Device_Token يفشل في الحفظ، THE FCM_Service SHALL تسجيل userId و error message
5. THE جميع رسائل الخطأ المعروضة للمستخدم SHALL تكون باللغة العربية

### Requirement 12: Firebase Cloud Function for Sending

**User Story:** كمطور، أريد استخدام Firebase Cloud Function لإرسال الإشعارات، حتى أضمن الأمان وعدم تعريض FCM server key في التطبيق.

#### Acceptance Criteria

1. THE Notification_Sender SHALL استدعاء Cloud Function باسم "sendNotification" لإرسال الإشعارات
2. THE Cloud Function SHALL تقبل parameters: teacherId, teacherName, message, targetAudience
3. THE Cloud Function SHALL التحقق من أن المستدعي هو مدرس من خلال Firebase Authentication
4. THE Cloud Function SHALL تحديد Topic المناسب بناءً على targetAudience ("all" أو "my_students")
5. THE Cloud Function SHALL إرسال الإشعار إلى Topic المحدد باستخدام FCM Admin SDK
6. IF Cloud Function تفشل في الإرسال، THEN THE Cloud Function SHALL إرجاع error response مع رسالة توضيحية
7. WHEN Cloud Function تنجح في الإرسال، THE Cloud Function SHALL إرجاع success response مع عدد الأجهزة المستهدفة

### Requirement 13: Notification Statistics Tracking

**User Story:** كمدرس، أريد معرفة عدد الطلاب الذين تم إرسال الإشعار لهم، حتى أتأكد من وصول الرسالة للجميع.

#### Acceptance Criteria

1. WHEN Cloud Function ترسل إشعار بنجاح، THE Cloud Function SHALL إرجاع عدد الأجهزة المستهدفة
2. WHEN عملية الإرسال تنجح، THE Send_Notification_Screen SHALL عرض رسالة "تم إرسال الإشعار لـ X طالب"
3. THE Cloud Function SHALL حفظ سجل الإشعار في collection "notification_logs" في Firestore
4. THE سجل الإشعار SHALL يحتوي على: teacherId, teacherName, message, targetAudience, sentAt, recipientCount

### Requirement 14: Notification History for Teachers

**User Story:** كمدرس، أريد رؤية سجل الإشعارات التي أرسلتها سابقاً، حتى أتتبع تواصلي مع الطلاب.

#### Acceptance Criteria

1. THE Send_Notification_Screen SHALL عرض زر "السجل" في AppBar
2. WHEN المدرس ينقر على زر "السجل"، THE التطبيق SHALL الانتقال إلى شاشة Notification_History_Screen
3. THE Notification_History_Screen SHALL عرض قائمة بجميع الإشعارات المرسلة من المدرس
4. THE كل إشعار في القائمة SHALL يعرض: التاريخ والوقت، الجمهور المستهدف، مختصر الرسالة، عدد المستلمين
5. WHEN المدرس ينقر على إشعار في القائمة، THE التطبيق SHALL عرض dialog بالنص الكامل للإشعار
6. THE Notification_History_Screen SHALL عرض الإشعارات مرتبة من الأحدث للأقدم
7. WHEN لا توجد إشعارات مرسلة، THE Notification_History_Screen SHALL عرض رسالة "لم ترسل أي إشعارات بعد"
