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

admin.initializeApp();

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

/**
 * Optional: Send welcome notification when new student is added
 * 
 * Trigger: Firestore onCreate
 * Collection: students
 */
exports.sendWelcomeNotification = functions.firestore
  .document('students/{studentId}')
  .onCreate(async (snap, context) => {
    try {
      const student = snap.data();
      const studentId = context.params.studentId;
      
      console.log(`👋 [WELCOME] Sending welcome notification to student: ${student.name}`);
      
      // Create welcome notification
      await admin.firestore()
        .collection('notifications')
        .add({
          senderId: 'system',
          senderName: 'ProfZone',
          senderRole: 'system',
          title: 'مرحباً بك في ProfZone! 🎓',
          body: `أهلاً ${student.name}! نتمنى لك تجربة تعليمية ممتعة ومفيدة.`,
          targetType: 'all_users', // This will be sent via the main function
          sentAt: admin.firestore.FieldValue.serverTimestamp(),
          customData: {
            type: 'welcome',
            studentId: studentId,
          },
        });
      
      console.log('✅ [WELCOME] Welcome notification created');
      
      return null;
    } catch (error) {
      console.error('❌ [WELCOME] Error:', error);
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
