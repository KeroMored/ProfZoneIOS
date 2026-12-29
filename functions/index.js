/**
 * Firebase Cloud Functions for ProfZone
 * 
 * ✅ Professional approach using FCM Topics
 * ✅ Zero Firestore reads for notifications
 * ✅ Instant delivery to thousands of users
 * ✅ Scalable and cost-effective
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const { defineString } = require('firebase-functions/params');

admin.initializeApp();

// Define LiveKit environment parameters
const LIVEKIT_URL = defineString('LIVEKIT_URL');
const LIVEKIT_API_KEY = defineString('LIVEKIT_API_KEY');
const LIVEKIT_API_SECRET = defineString('LIVEKIT_API_SECRET');

/**
 * Send notification to FCM Topic when new notification is created
 * 
 * Trigger: Firestore onCreate
 * Collection: notifications
 * 
 * This function:
 * 1. Reads the notification document (1 read)
 * 2. Determines the appropriate FCM topic
 * 3. Sends notification to topic (ZERO Firestore reads!)
 * 4. Updates notification with sent status
 * 
 * Cost: ~$0.00006 per notification (basically free)
 */
exports.sendNotificationToTopic = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    try {
      const notificationId = context.params.notificationId;
      const notification = snap.data();
      
      console.log('📤 [NOTIFICATION] Starting send process...');
      console.log(`📋 [NOTIFICATION] ID: ${notificationId}`);
      console.log(`👤 [NOTIFICATION] Sender: ${notification.senderName} (${notification.senderId})`);
      console.log(`🎯 [NOTIFICATION] Target: ${notification.targetType}`);
      console.log(`📝 [NOTIFICATION] Title: ${notification.title}`);
      console.log(`📝 [NOTIFICATION] Body: ${notification.body}`);
      
      // Validate notification data
      if (!notification.senderId || !notification.targetType || !notification.body) {
        console.error('❌ [NOTIFICATION] Invalid notification data');
        await snap.ref.update({
          sent: false,
          error: 'Invalid notification data',
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return null;
      }
      
      // Determine which FCM topic to send to
      let topic;
      let topicDescription;
      
      if (notification.targetType === 'all_users') {
        topic = 'all_users';
        topicDescription = 'All users (students + teachers + admins)';
      } else if (notification.targetType === 'all_students') {
        topic = 'all_students';
        topicDescription = 'All students';
      } else if (notification.targetType === 'all_teachers') {
        topic = 'all_teachers';
        topicDescription = 'All teachers';
      } else if (notification.targetType === 'my_students') {
        // Send to specific teacher's students
        topic = `teacher_${notification.senderId}`;
        topicDescription = `Students of teacher ${notification.senderName}`;
      } else {
        console.error(`❌ [NOTIFICATION] Unknown target type: ${notification.targetType}`);
        await snap.ref.update({
          sent: false,
          error: `Unknown target type: ${notification.targetType}`,
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return null;
      }
      
      console.log(`🎯 [NOTIFICATION] Target topic: ${topic}`);
      console.log(`📢 [NOTIFICATION] Target description: ${topicDescription}`);
      
      // Prepare FCM message
      const message = {
        topic: topic,
        notification: {
          title: notification.title || notification.senderName,
          body: notification.body,
        },
        data: {
          notificationId: notificationId,
          senderId: notification.senderId,
          senderName: notification.senderName,
          senderRole: notification.senderRole || 'teacher',
          targetType: notification.targetType,
          sentAt: new Date().toISOString(),
          // Add custom data if needed
          ...(notification.customData || {}),
        },
        // Android-specific options
        android: {
          priority: 'high',
          notification: {
            channelId: 'high_importance_channel',
            sound: 'default',
            priority: 'high',
            defaultVibrateTimings: true,
            defaultSound: true,
            defaultLightSettings: true,
            // Large icon (app icon)
            icon: 'ic_notification',
            // Notification color (teal from your theme)
            color: '#5fbdba',
          },
        },
        // iOS-specific options
        apns: {
          headers: {
            'apns-priority': '10', // High priority
          },
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
              alert: {
                title: notification.title || notification.senderName,
                body: notification.body,
              },
            },
          },
        },
      };
      
      console.log('📨 [NOTIFICATION] Sending to FCM...');
      
      // Send notification to FCM Topic
      // This sends to ALL devices subscribed to this topic
      // ZERO Firestore reads! Just one FCM API call.
      const response = await admin.messaging().send(message);
      
      console.log('✅ [NOTIFICATION] Successfully sent to FCM!');
      console.log(`📬 [NOTIFICATION] FCM Response: ${response}`);
      
      // Update notification document with success status
      await snap.ref.update({
        sent: true,
        sentToTopic: topic,
        fcmMessageId: response,
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
        deliveryStatus: 'sent',
      });
      
      console.log('💾 [NOTIFICATION] Updated notification status in Firestore');
      console.log('🎉 [NOTIFICATION] Process completed successfully!');
      
      return {
        success: true,
        messageId: response,
        topic: topic,
      };
      
    } catch (error) {
      console.error('❌ [NOTIFICATION] Error:', error);
      console.error('❌ [NOTIFICATION] Error code:', error.code);
      console.error('❌ [NOTIFICATION] Error message:', error.message);
      console.error('❌ [NOTIFICATION] Stack trace:', error.stack);
      
      // Update notification with error status
      try {
        await snap.ref.update({
          sent: false,
          error: error.message,
          errorCode: error.code || 'unknown',
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
          deliveryStatus: 'failed',
        });
      } catch (updateError) {
        console.error('❌ [NOTIFICATION] Failed to update error status:', updateError);
      }
      
      // Don't throw - we don't want to retry on permanent failures
      return {
        success: false,
        error: error.message,
      };
    }
  });

// ============================================
// 📥 إشعارات الطالب — صفحة الإشعارات
// ============================================

/**
 * بترجّع للطالب كل الإشعارات اللي تخصه من غير أي نسخ لكل طالب:
 *  1) البث الموجه للكل (targetType = all_users)
 *  2) البث اللي مدرسينه بعتوه (targetType = my_students + senderId بتاعهم)
 *  3) إشعاراته الشخصية (user_notifications/{studentId}/notifications)
 *
 * المصدر الوحيد للحقيقة هو مستند notifications اللي بيتكتب وقت الإرسال،
 * فالإشعار بيفضل موجود حتى لو الطالب مسح الـ push من موبايله.
 *
 * التكلفة: مستند الطالب + روابط مدرسينه + آخر 120 إشعار + صندوقه الشخصي.
 * مفيش كتابة لأي مستند لكل طالب، ومفيش composite index مطلوب.
 */
exports.getStudentNotifications = functions.https.onCall(async (data, context) => {
  try {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'المستخدم غير مسجل دخول'
      );
    }

    const uid = context.auth.uid;
    const pageSize = Math.min(Math.max(Number(data && data.limit) || 15, 1), 50);
    const beforeMillis = Number(data && data.before) || null;
    const SCAN_WINDOW = 120;

    const db = admin.firestore();

    // 1) مين الطالب صاحب الجلسة دي؟
    let studentId = null;
    const byAuth = await db
      .collection('users')
      .where('currentAuthUid', '==', uid)
      .where('role', '==', 'student')
      .limit(1)
      .get();

    if (!byAuth.empty) studentId = byAuth.docs[0].id;

    if (!studentId) {
      const direct = await db.collection('users').doc(uid).get();
      if (direct.exists && direct.data().role === 'student') studentId = direct.id;
    }

    if (!studentId) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'مفيش حساب طالب مرتبط بالجلسة دي'
      );
    }

    // 2) مدرسينه (الروابط النشطة)
    const links = await db
      .collection('teacher_student_links')
      .where('studentId', '==', studentId)
      .where('isActive', '==', true)
      .get();

    const teacherIds = [
      ...new Set(links.docs.map((d) => d.data().teacherId).filter(Boolean)),
    ];

    // 3) البث — نافذة من الأحدث، والفلترة في الميموري
    let notifQuery = db.collection('notifications').orderBy('sentAt', 'desc');
    if (beforeMillis) {
      notifQuery = notifQuery.where(
        'sentAt',
        '<',
        admin.firestore.Timestamp.fromMillis(beforeMillis)
      );
    }
    const notifSnap = await notifQuery.limit(SCAN_WINDOW).get();

    const items = [];
    notifSnap.docs.forEach((doc) => {
      const n = doc.data() || {};
      const forEveryone = n.targetType === 'all_users';
      const forMyTeacher =
        n.targetType === 'my_students' && teacherIds.includes(n.senderId);
      if (!forEveryone && !forMyTeacher) return;

      const ts = n.sentAt || null;
      items.push({
        id: doc.id,
        kind: 'broadcast',
        audience: forEveryone ? 'all' : 'teacher',
        senderId: n.senderId || '',
        senderName: n.senderName || n.title || 'مدرس',
        title: n.title || '',
        body: n.body || '',
        dateMillis: ts && ts.toMillis ? ts.toMillis() : null,
        isRead: null,
      });
    });

    // 4) صندوق الطالب الشخصي (الترحيب)
    const inbox = await db
      .collection('user_notifications')
      .doc(studentId)
      .collection('notifications')
      .orderBy('receivedAt', 'desc')
      .limit(30)
      .get();

    inbox.docs.forEach((doc) => {
      const n = doc.data() || {};
      const ts = n.receivedAt || n.sentAt || null;
      items.push({
        id: doc.id,
        kind: 'personal',
        audience: 'student',
        senderId: n.senderId || 'system',
        senderName: n.senderName || 'ProfZone',
        title: n.title || '',
        body: n.body || '',
        dateMillis: ts && ts.toMillis ? ts.toMillis() : null,
        isRead: n.isRead === true,
      });
    });

    items.sort((a, b) => (b.dateMillis || 0) - (a.dateMillis || 0));

    const merged = beforeMillis
      ? items.filter((i) => (i.dateMillis || 0) < beforeMillis)
      : items;
    const page = merged.slice(0, pageSize);

    return {
      success: true,
      studentId,
      teacherCount: teacherIds.length,
      items: page,
      hasMore: merged.length > pageSize,
      nextBefore: page.length ? page[page.length - 1].dateMillis : null,
    };
  } catch (error) {
    console.error('❌ [STUDENT_NOTIFICATIONS] Error:', error);
    if (error instanceof functions.https.HttpsError) throw error;
    throw new functions.https.HttpsError(
      'internal',
      (error && error.message) || 'حصل خطأ في تحميل الإشعارات'
    );
  }
});

/**
 * Optional: Clean up old notifications (runs daily)
 * 
 * Removes notifications older than 30 days to save storage costs
 */
exports.cleanupOldNotifications = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async (context) => {
    try {
      console.log('🧹 [CLEANUP] Starting old notifications cleanup...');
      
      const thirtyDaysAgo = new Date();
      thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);
      
      const snapshot = await admin.firestore()
        .collection('notifications')
        .where('sentAt', '<', admin.firestore.Timestamp.fromDate(thirtyDaysAgo))
        .limit(500) // Process in batches
        .get();
      
      if (snapshot.empty) {
        console.log('✅ [CLEANUP] No old notifications to delete');
        return null;
      }
      
      console.log(`🗑️ [CLEANUP] Found ${snapshot.size} old notifications`);
      
      const batch = admin.firestore().batch();
      snapshot.docs.forEach(doc => {
        batch.delete(doc.ref);
      });
      
      await batch.commit();
      
      console.log(`✅ [CLEANUP] Deleted ${snapshot.size} old notifications`);
      
      return {
        deleted: snapshot.size,
      };
    } catch (error) {
      console.error('❌ [CLEANUP] Error:', error);
      return null;
    }
  });

// ============================================
// 👋 WELCOME NOTIFICATION — للطالب الجديد بس
// ============================================

const WELCOME_TITLE = 'مرحباً بك في ProfZone! 🎓';

function welcomeBody(studentName) {
  return `أهلاً ${studentName}! نتمنى لك تجربة تعليمية ممتعة ومفيدة.`;
}

function welcomeRef(studentId) {
  return admin.firestore()
    .collection('user_notifications')
    .doc(studentId)
    .collection('notifications')
    .doc('welcome');
}

/**
 * رسالة FCM لجهاز الطالب نفسه (مش topic، فمفيش حد تاني بيستقبلها).
 */
function buildWelcomeMessage({ token, title, body, studentId }) {
  return {
    token,
    notification: { title, body },
    data: {
      notificationId: `welcome_${studentId}`,
      senderId: 'system',
      senderName: 'ProfZone',
      senderRole: 'system',
      targetType: 'student',
      type: 'welcome',
      studentId: String(studentId),
      sentAt: new Date().toISOString(),
    },
    android: {
      priority: 'high',
      notification: {
        channelId: 'high_importance_channel',
        sound: 'default',
        priority: 'high',
        defaultVibrateTimings: true,
        defaultSound: true,
        defaultLightSettings: true,
        icon: 'ic_notification',
        color: '#5fbdba',
      },
    },
    apns: {
      headers: { 'apns-priority': '10' },
      payload: {
        aps: {
          sound: 'default',
          badge: 1,
          alert: { title, body },
        },
      },
    },
  };
}

/**
 * يبعت الترحيب لجهاز الطالب لو عنده توكن مسجّل.
 * بيرجع messageId، أو null لو الطالب لسه مفيش له جهاز.
 */
async function pushWelcomeToStudent(studentId, { title, body }) {
  const tokenDoc = await admin.firestore()
    .collection('fcm_tokens')
    .doc(studentId)
    .get();

  const token = tokenDoc.exists ? tokenDoc.data().token : null;
  if (!token) return null;

  return admin.messaging().send(
    buildWelcomeMessage({ token, title, body, studentId })
  );
}

/**
 * 👋 إشعار الترحيب لما المدرس يضيف طالب جديد
 *
 * Trigger: Firestore onCreate على students/{studentId}
 *
 * بيوصل للطالب الجديد بس:
 *  - بيتكتب في صندوق إشعارات الطالب نفسه (user_notifications/{studentId})
 *  - وبيتبعت push على جهاز الطالب
 *
 * الطالب الجديد لسه ماعملش حساب ولا عنده جهاز، فالبوش عادةً بيستنى:
 * المستند بيفضل pushPending لحد أول تسجيل دخول للطالب، و
 * deliverPendingWelcomeOnLogin بيبعته ساعتها.
 *
 * مفيش كتابة في collection الإشعارات العامة (notifications) خلاص:
 * دي بتتبعت لـ topics زي all_users، وكل جهاز مسجل داخل مشترك فيها —
 * وده اللي كان بيخلي إشعار الطالب يوصل على موبايل المدرس.
 */
exports.sendWelcomeNotification = functions.firestore
  .document('students/{studentId}')
  .onCreate(async (snap, context) => {
    try {
      const studentId = context.params.studentId;
      const student = snap.data() || {};
      const title = WELCOME_TITLE;
      const body = welcomeBody(student.name || '');

      console.log(`👋 [WELCOME] New student ${studentId} (${student.name || ''})`);

      const ref = welcomeRef(studentId);
      await ref.set({
        senderId: 'system',
        senderName: 'ProfZone',
        senderRole: 'system',
        title,
        body,
        targetType: 'student',
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
        receivedAt: admin.firestore.FieldValue.serverTimestamp(),
        isRead: false,
        pushPending: true,
        customData: { type: 'welcome', studentId: String(studentId) },
      });

      // طالب عنده التطبيق أصلاً: الترحيب يروح له على طول.
      const messageId = await pushWelcomeToStudent(studentId, { title, body });

      if (messageId) {
        await ref.update({
          pushPending: false,
          pushMessageId: messageId,
          pushedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        console.log(`✅ [WELCOME] Pushed welcome to student ${studentId}`);
      } else {
        console.log(`⏳ [WELCOME] No device yet for student ${studentId} — waiting for first sign-in`);
      }

      return null;
    } catch (error) {
      console.error('❌ [WELCOME] Error:', error);
      return null;
    }
  });

/**
 * يبعت الترحيب المستني أول ما الطالب يسجل دخول على جهازه.
 *
 * Trigger: Firestore onCreate على fcm_tokens/{studentId}
 * تطبيق الطالب بيحفظ توكن الجهاز بعد نجاح تسجيل الدخول مباشرة، فدي أول
 * لحظة يكون فيها الطالب متاح على موبايله.
 */
exports.deliverPendingWelcomeOnLogin = functions.firestore
  .document('fcm_tokens/{studentId}')
  .onCreate(async (snap, context) => {
    try {
      const studentId = context.params.studentId;
      const tokenData = snap.data() || {};

      if (tokenData.role && tokenData.role !== 'student') return null;
      if (!tokenData.token) return null;

      const ref = welcomeRef(studentId);
      const welcomeSnap = await ref.get();
      if (!welcomeSnap.exists) return null;

      const welcome = welcomeSnap.data() || {};
      if (welcome.pushPending !== true) return null;

      const messageId = await admin.messaging().send(
        buildWelcomeMessage({
          token: tokenData.token,
          title: welcome.title || WELCOME_TITLE,
          body: welcome.body ||
            'أهلاً بيك في ProfZone! نتمنى لك تجربة تعليمية ممتعة ومفيدة.',
          studentId,
        })
      );

      await ref.update({
        pushPending: false,
        pushMessageId: messageId,
        pushedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ [WELCOME] Pending welcome delivered to student ${studentId} on first sign-in`);
      return null;
    } catch (error) {
      console.error('❌ [WELCOME] Error delivering pending welcome:', error);
      return null;
    }
  });

/**
 * Optional: Log notification analytics
 * 
 * This can be used to track notification delivery and engagement
 */
exports.logNotificationAnalytics = functions.firestore
  .document('notifications/{notificationId}')
  .onUpdate(async (change, context) => {
    try {
      const before = change.before.data();
      const after = change.after.data();
      
      // Only log if notification was sent
      if (!before.sent && after.sent) {
        const notificationId = context.params.notificationId;
        
        // Log to analytics collection
        await admin.firestore()
          .collection('analytics_daily')
          .doc(new Date().toISOString().split('T')[0]) // YYYY-MM-DD
          .set({
            notificationsSent: admin.firestore.FieldValue.increment(1),
            [`notificationsByTopic.${after.sentToTopic}`]: admin.firestore.FieldValue.increment(1),
            lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
          }, { merge: true });
        
        console.log(`📊 [ANALYTICS] Logged notification ${notificationId}`);
      }
      
      return null;
    } catch (error) {
      console.error('❌ [ANALYTICS] Error:', error);
      return null;
    }
  });

/**
 * 🎯 Auto-subscribe student to teacher's topic when link is created
 * 
 * Trigger: Firestore onCreate
 * Collection: teacher_student_links
 * 
 * This function automatically subscribes a student to their teacher's
 * FCM topic when the teacher adds them, so the student receives
 * notifications immediately without needing to logout/login.
 * 
 * Cost: FREE (within Firebase limits)
 * - Cloud Functions: 2M free invocations/month
 * - Firestore reads: 50K free/day
 * - FCM subscribeToTopic: Unlimited free
 */
exports.subscribeStudentToTeacherTopic = functions.firestore
  .document('teacher_student_links/{linkId}')
  .onCreate(async (snap, context) => {
    try {
      const linkId = context.params.linkId;
      const link = snap.data();
      
      console.log(`📌 [SUBSCRIBE] New link created: ${linkId}`);
      console.log(`👤 [SUBSCRIBE] Student: ${link.studentId}`);
      console.log(`👨‍🏫 [SUBSCRIBE] Teacher: ${link.teacherId}`);
      
      // Validate required fields
      if (!link.studentId || !link.teacherId) {
        console.error('❌ [SUBSCRIBE] Missing studentId or teacherId');
        return null;
      }
      
      // Only subscribe if link is active
      if (link.isActive !== true) {
        console.log('⚠️ [SUBSCRIBE] Link is not active, skipping subscription');
        return null;
      }
      
      // Get student's FCM token from fcm_tokens collection
      const tokenDoc = await admin.firestore()
        .collection('fcm_tokens')
        .doc(link.studentId)
        .get();
      
      if (!tokenDoc.exists) {
        console.log(`⚠️ [SUBSCRIBE] No FCM token found for student ${link.studentId}`);
        console.log('ℹ️ [SUBSCRIBE] Student will be subscribed when they login');
        return null;
      }
      
      const tokenData = tokenDoc.data();
      const fcmToken = tokenData.token;
      
      if (!fcmToken) {
        console.error(`❌ [SUBSCRIBE] Empty token for student ${link.studentId}`);
        return null;
      }
      
      console.log(`🔑 [SUBSCRIBE] Found FCM token for student ${link.studentId}`);
      
      // Determine the topic to subscribe to
      const topic = `teacher_${link.teacherId}`;
      
      console.log(`📢 [SUBSCRIBE] Subscribing to topic: ${topic}`);
      
      // Subscribe this specific token to teacher's topic
      await admin.messaging().subscribeToTopic([fcmToken], topic);
      
      console.log(`✅ [SUBSCRIBE] Successfully subscribed student ${link.studentId} to ${topic}`);
      
      return {
        success: true,
        studentId: link.studentId,
        teacherId: link.teacherId,
        topic: topic,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      };
      
    } catch (error) {
      console.error('❌ [SUBSCRIBE] Error:', error);
      console.error('❌ [SUBSCRIBE] Error code:', error.code);
      console.error('❌ [SUBSCRIBE] Error message:', error.message);
      
      // Don't throw - we don't want to retry on errors
      return {
        success: false,
        error: error.message,
      };
    }
  });

// ============================================
// 🎥 LIVEKIT LIVE STREAMING FUNCTIONS
// ============================================

const { AccessToken, TrackSource, WebhookReceiver } = require('livekit-server-sdk');
const crypto = require('crypto');

/**
 * Create LiveKit access token for joining a live session
 * 
 * @param {string} roomName - The room name (live session ID)
 * @param {string} role - 'teacher' or 'student'
 * @param {string} uid - User ID
 * @returns {object} - { token, wsUrl }
 */
/**
 * بيدوّر على مستند اللايف بـ roomName.
 * مهم: roomName مش هو الـ document id، فمينفعش نستخدم .doc(roomName).
 * @returns {Promise<FirebaseFirestore.QueryDocumentSnapshot|null>}
 */
async function findLiveByRoomName(roomName) {
  const snapshot = await admin.firestore()
    .collection('lives')
    .where('roomName', '==', roomName)
    .limit(1)
    .get();

  if (snapshot.empty) return null;
  return snapshot.docs[0];
}

exports.createLiveToken = functions.https.onCall(async (data, context) => {
  try {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'المستخدم غير مسجل دخول'
      );
    }

    const { roomName, role } = data;
    const uid = context.auth.uid;

    console.log(`🎥 [LIVEKIT] Token request: roomName=${roomName}, role=${role}, uid=${uid}`);

    // Validate inputs
    if (!roomName || !role) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'roomName و role مطلوبان'
      );
    }

    if (role !== 'teacher' && role !== 'student') {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'role يجب أن يكون teacher أو student'
      );
    }

    // Get LiveKit credentials from environment
    const livekitUrl = LIVEKIT_URL.value();
    const livekitApiKey = LIVEKIT_API_KEY.value();
    const livekitApiSecret = LIVEKIT_API_SECRET.value();

    if (!livekitUrl || !livekitApiKey || !livekitApiSecret) {
      console.error('❌ [LIVEKIT] Missing environment variables');
      throw new functions.https.HttpsError(
        'failed-precondition',
        'LiveKit configuration missing'
      );
    }

    // Get live session from Firestore using roomName field
    const liveSnapshot = await admin.firestore()
      .collection('lives')
      .where('roomName', '==', roomName)
      .limit(1)
      .get();

    if (liveSnapshot.empty) {
      throw new functions.https.HttpsError(
        'not-found',
        'جلسة اللايف غير موجودة'
      );
    }

    const liveDoc = liveSnapshot.docs[0];
    const liveData = liveDoc.data();

    // Verify teacher owns this live
    if (role === 'teacher' && liveData.teacherId !== uid) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'أنت لست صاحب هذه الجلسة'
      );
    }

    // For students, verify they are in an allowed group
    if (role === 'student') {
      // الطالب بيسجل دخول بـ anonymous auth، فالـ auth uid بتاعه مش هو الـ id
      // اللي التطبيق بيستخدمه (users doc id = studentCode). فبنجيب هويته
      // الحقيقية من users عن طريق currentAuthUid، ونستخدم كل الاحتمالات.
      const candidateIds = new Set([uid]);
      let userDoc = null;

      try {
        const byAuthUid = await admin.firestore()
          .collection('users')
          .where('currentAuthUid', '==', uid)
          .limit(1)
          .get();

        if (!byAuthUid.empty) {
          userDoc = byAuthUid.docs[0];
        } else {
          // حسابات الإيميل/الباسورد (مدرس أو طالب قديم) الـ doc id = الـ uid
          const direct = await admin.firestore()
            .collection('users')
            .doc(uid)
            .get();
          if (direct.exists) userDoc = direct;
        }
      } catch (e) {
        console.warn('⚠️ [LIVEKIT] Could not resolve user doc for', uid, e.message);
      }

      if (userDoc) {
        const userData = userDoc.data() || {};
        candidateIds.add(userDoc.id);
        if (userData.studentId) candidateIds.add(String(userData.studentId));
        if (userData.studentCode) candidateIds.add(String(userData.studentCode));
      }

      // Firestore whereIn بحد أقصى 10 عناصر — بنقسّم لو زادوا
      const ids = Array.from(candidateIds).filter(Boolean);
      const chunks = [];
      for (let i = 0; i < ids.length; i += 10) {
        chunks.push(ids.slice(i, i + 10));
      }

      const linksSnapshots = await Promise.all(
        chunks.map((chunk) =>
          admin.firestore()
            .collection('teacher_student_links')
            .where('studentId', 'in', chunk)
            .get()
        )
      );

      const studentGroupIds = linksSnapshots
        .flatMap((snap) => snap.docs.map((doc) => doc.data().groupId))
        .filter((gid) => gid != null && gid !== '');

      // Check if student is in any of the allowed groups
      const allowedGroups = liveData.groupIds || [];
      const hasPermission = studentGroupIds.some(gid => allowedGroups.includes(gid));

      console.log(
        `🔎 [LIVEKIT] student ids=${JSON.stringify(ids)} ` +
        `groups=${JSON.stringify([...new Set(studentGroupIds)])} ` +
        `allowed=${JSON.stringify(allowedGroups)} ok=${hasPermission}`
      );

      if (!hasPermission) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'أنت غير مسموح لك بالدخول لهذا Live'
        );
      }
    }

    // Create LiveKit Access Token
    const at = new AccessToken(livekitApiKey, livekitApiSecret, {
      identity: uid,
      ttl: '2h', // 2 hours
    });

    // Set permissions based on role
    if (role === 'teacher') {
      // Teacher: can publish video + audio, is room admin
      at.addGrant({
        roomJoin: true,
        room: roomName,
        canPublish: true,
        canPublishData: true,
        canSubscribe: true,
        roomAdmin: true,
      });
    } else {
      // Student: بيتفرج بس. مسموح له ينشر المايك فقط (مش الكاميرا)،
      // والتطبيق بيخلي المايك مقفول لحد ما المدرس يفتحه من شاشة الأيدي.
      // من غير canPublish: true الطالب مش هيعرف يتكلم خالص حتى بعد إذن المدرس.
      //
      // مهم: canPublishSources لازم تكون قيم TrackSource (أرقام) من الـ SDK،
      // مش نص. تمرير النص 'microphone' بيرمي TypeError وقت toJwt.
      // ولو النسخة المتركّبة مفيهاش TrackSource، بنسيب الحقل خالص عشان
      // التوكن مايفشلش أبدًا.
      const studentGrant = {
        roomJoin: true,
        room: roomName,
        canPublish: true,
        canPublishData: true, // For chat/hand raise
        canSubscribe: true,
      };
      if (TrackSource && typeof TrackSource.MICROPHONE === 'number') {
        studentGrant.canPublishSources = [TrackSource.MICROPHONE];
      }
      at.addGrant(studentGrant);
    }

    const token = await at.toJwt();

    console.log(`✅ [LIVEKIT] Token created for ${role}: ${uid}`);

    return {
      token,
      wsUrl: livekitUrl,
      roomName,
    };

  } catch (error) {
    console.error('❌ [LIVEKIT] Error creating token:', error);
    throw error;
  }
});

/**
 * Grant mic permission to a student
 * Teacher only
 */
exports.grantMic = functions.https.onCall(async (data, context) => {
  try {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'المستخدم غير مسجل دخول'
      );
    }

    const { roomName, studentUid } = data;
    const teacherUid = context.auth.uid;

    console.log(`🎤 [LIVEKIT] Grant mic: room=${roomName}, student=${studentUid}, teacher=${teacherUid}`);

    // Validate inputs
    if (!roomName || !studentUid) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'roomName و studentUid مطلوبان'
      );
    }

    // Verify teacher owns this live
    // roomName مش هو الـ document id، فبندور على المستند اللي فيه نفس roomName
    const liveDoc = await findLiveByRoomName(roomName);

    if (!liveDoc) {
      throw new functions.https.HttpsError(
        'not-found',
        'جلسة اللايف غير موجودة'
      );
    }

    const liveData = liveDoc.data();

    if (liveData.teacherId !== teacherUid) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'أنت لست صاحب هذه الجلسة'
      );
    }

    // Update participant permissions in LiveKit
    // Note: This requires LiveKit Admin API - will be handled in Flutter app
    // Here we just update Firestore to track who has mic permission

    await liveDoc.ref.update({
      [`micPermissions.${studentUid}`]: true,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`✅ [LIVEKIT] Mic granted to ${studentUid}`);

    return {
      success: true,
      studentUid,
      hasMicPermission: true,
    };

  } catch (error) {
    console.error('❌ [LIVEKIT] Error granting mic:', error);
    throw error;
  }
});

/**
 * Revoke mic permission from a student
 * Teacher only
 */
exports.revokeMic = functions.https.onCall(async (data, context) => {
  try {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'المستخدم غير مسجل دخول'
      );
    }

    const { roomName, studentUid } = data;
    const teacherUid = context.auth.uid;

    console.log(`🎤 [LIVEKIT] Revoke mic: room=${roomName}, student=${studentUid}, teacher=${teacherUid}`);

    // Validate inputs
    if (!roomName || !studentUid) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'roomName و studentUid مطلوبان'
      );
    }

    // Verify teacher owns this live
    // roomName مش هو الـ document id، فبندور على المستند اللي فيه نفس roomName
    const liveDoc = await findLiveByRoomName(roomName);

    if (!liveDoc) {
      throw new functions.https.HttpsError(
        'not-found',
        'جلسة اللايف غير موجودة'
      );
    }

    const liveData = liveDoc.data();

    if (liveData.teacherId !== teacherUid) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'أنت لست صاحب هذه الجلسة'
      );
    }

    // Update participant permissions
    await liveDoc.ref.update({
      [`micPermissions.${studentUid}`]: false,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`✅ [LIVEKIT] Mic revoked from ${studentUid}`);

    return {
      success: true,
      studentUid,
      hasMicPermission: false,
    };

  } catch (error) {
    console.error('❌ [LIVEKIT] Error revoking mic:', error);
    throw error;
  }
});

/**
 * LiveKit Webhook Handler
 * 
 * Handles events from LiveKit server:
 * - participant_joined
 * - participant_left
 * - room_finished
 */
exports.livekitWebhook = functions.https.onRequest(async (req, res) => {
  try {
    console.log('🔔 [LIVEKIT-WEBHOOK] Received event');

    // Verify webhook signature
    const livekitApiKey = LIVEKIT_API_KEY.value();
    const livekitApiSecret = LIVEKIT_API_SECRET.value();

    if (!livekitApiSecret) {
      console.error('❌ [LIVEKIT-WEBHOOK] Missing API secret');
      return res.status(500).send('Configuration error');
    }

    // LiveKit 1.x بيبعت JWT في هيدر Authorization، والنسخ القديمة كانت
    // بتبعت HMAC في livekit-signature. بنقبل الاتنين.
    const rawBody = req.rawBody
      ? req.rawBody.toString('utf8')
      : JSON.stringify(req.body);

    const authHeader = req.headers['authorization'] || req.headers['Authorization'];
    const legacySignature = req.headers['livekit-signature'];

    let event = null;

    if (authHeader) {
      try {
        const receiver = new WebhookReceiver(livekitApiKey, livekitApiSecret);
        const token = String(authHeader).replace(/^Bearer\s+/i, '').trim();
        event = await receiver.receive(rawBody, token);
      } catch (e) {
        console.error('❌ [LIVEKIT-WEBHOOK] Authorization header rejected:', e.message);
      }
    }

    if (!event && legacySignature) {
      const hash = crypto
        .createHmac('sha256', livekitApiSecret)
        .update(rawBody)
        .digest('base64');

      if (hash === legacySignature) {
        event = req.body;
      } else {
        console.error('❌ [LIVEKIT-WEBHOOK] Invalid livekit-signature');
      }
    }

    if (!event) {
      console.error('❌ [LIVEKIT-WEBHOOK] Unauthorized: no valid signature');
      return res.status(401).send('Unauthorized');
    }
    console.log(`📋 [LIVEKIT-WEBHOOK] Event type: ${event.event}`);

    switch (event.event) {
      case 'participant_joined':
        await handleParticipantJoined(event);
        break;

      case 'participant_left':
        await handleParticipantLeft(event);
        break;

      case 'room_finished':
        await handleRoomFinished(event);
        break;

      default:
        console.log(`ℹ️ [LIVEKIT-WEBHOOK] Unhandled event: ${event.event}`);
    }

    return res.status(200).send('OK');

  } catch (error) {
    console.error('❌ [LIVEKIT-WEBHOOK] Error:', error);
    return res.status(500).send('Internal error');
  }
});

/**
 * Handle participant joined event
 */
async function handleParticipantJoined(event) {
  const { room, participant } = event;
  const roomName = room?.name;
  const participantId = participant?.identity;

  try {
    console.log(`👤 [JOIN] Participant ${participantId} joined room ${roomName}`);

    // roomName مش هو الـ document id — لازم نجيب المستند الحقيقي
    const liveDoc = await findLiveByRoomName(roomName);
    if (!liveDoc) {
      console.error(`❌ [JOIN] No live document with roomName=${roomName}`);
      return;
    }

    // التطبيق نفسه بيسجّل الحضور (join/leave + تراكم الدقايق)، فالفانكشن
    // بتعمل المستند بس لو مش موجود — عشان مايحصلش عدّ مزدوج.
    // Firestore بيرفض الـ sentinel (serverTimestamp) جوه array، فبنكتب
    // Timestamp حقيقي، والكتابة في try لوحدها عشان عدّاد المشاهدين
    // مايتأثرش لو فشلت.
    try {
      const attendanceRef = liveDoc.ref.collection('attendance').doc(participantId);
      const attendanceDoc = await attendanceRef.get();

      if (!attendanceDoc.exists) {
        const now = admin.firestore.Timestamp.now();
        await attendanceRef.set({
          joinedAt: now,
          joins: [now],
          lastJoinedAt: now,
          totalMinutes: 0,
        });
        console.log(`📝 [JOIN] Attendance doc created for ${participantId}`);
      }
    } catch (attendanceError) {
      console.error(
        `❌ [JOIN] Attendance write failed for ${participantId} in room ${roomName}:`,
        attendanceError
      );
    }

    // Update viewer count — بيفضل شغال حتى لو كتابة الحضور فشلت
    await liveDoc.ref.update({
      viewerCount: admin.firestore.FieldValue.increment(1),
    });

    console.log(`✅ [JOIN] Viewer count incremented for ${participantId}`);

  } catch (error) {
    console.error(
      `❌ [JOIN] Error handling participant ${participantId} in room ${roomName}:`,
      error
    );
  }
}

/**
 * Handle participant left event
 */
async function handleParticipantLeft(event) {
  try {
    const { room, participant } = event;
    const roomName = room.name;
    const participantId = participant.identity;

    console.log(`👋 [LEAVE] Participant ${participantId} left room ${roomName}`);

    const liveDoc = await findLiveByRoomName(roomName);
    if (!liveDoc) {
      console.error(`❌ [LEAVE] No live document with roomName=${roomName}`);
      return;
    }

    // Update attendance
    const attendanceRef = liveDoc.ref.collection('attendance').doc(participantId);

    const attendanceDoc = await attendanceRef.get();

    if (attendanceDoc.exists) {
      const data = attendanceDoc.data();
      const joinedAt = data.joinedAt?.toDate();
      const alreadyClosed = data.leftAt != null || (data.totalMinutes || 0) > 0;

      // لو التطبيق سجّل الجلسة بالفعل (leftAt أو دقايق متجمّعة) مش بنلمسها.
      if (joinedAt && !alreadyClosed) {
        const durationMinutes = Math.max(
          0,
          Math.floor((Date.now() - joinedAt.getTime()) / 60000)
        );

        await attendanceRef.update({
          leftAt: admin.firestore.FieldValue.serverTimestamp(),
          totalMinutes: durationMinutes,
        });

        console.log(`✅ [LEAVE] Duration (fallback): ${durationMinutes} minutes`);
      }
    }

    // Update viewer count
    await liveDoc.ref.update({
      viewerCount: admin.firestore.FieldValue.increment(-1),
    });

  } catch (error) {
    console.error('❌ [LEAVE] Error:', error);
  }
}

/**
 * Handle room finished event
 */
async function handleRoomFinished(event) {
  try {
    const { room } = event;
    const roomName = room.name;

    console.log(`🏁 [FINISH] Room ${roomName} finished`);

    const liveDoc = await findLiveByRoomName(roomName);
    if (!liveDoc) {
      console.error(`❌ [FINISH] No live document with roomName=${roomName}`);
      return;
    }

    // Update live status
    await liveDoc.ref.update({
      status: 'ended',
      endedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`✅ [FINISH] Live ${roomName} marked as ended`);

  } catch (error) {
    console.error('❌ [FINISH] Error:', error);
  }
}
