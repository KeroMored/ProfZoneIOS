/**
 * Cloud Functions لتطبيق Mallawi Study
 * 
 * الوظائف:
 * 1. sendSubscriptionNotification: إرسال إشعار FCM عند طلب اشتراك جديد
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');

// تهيئة Firebase Admin
admin.initializeApp();

/**
 * إرسال إشعار FCM عند إضافة طلب اشتراك جديد
 * 
 * Trigger: onCreate في notifications collection
 * Flow:
 * 1. الطالب يقدم طلب اشتراك
 * 2. التطبيق يحفظ document في notifications
 * 3. هذه الدالة تُنفذ تلقائياً
 * 4. تجلب FCM token للمدرس
 * 5. ترسل إشعار FCM
 */
exports.sendSubscriptionNotification = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notification = snap.data();
    const notificationId = context.params.notificationId;
    
    console.log('🔔 New notification created:', notificationId);
    console.log('📄 Notification data:', notification);
    
    // التحقق من نوع الإشعار
    if (notification.type !== 'subscription_request') {
      console.log('⏭️ Not a subscription notification, skipping FCM');
      return null;
    }
    
    const userId = notification.userId; // المدرس
    
    try {
      // جلب FCM token للمدرس من fcm_tokens collection
      const tokenDoc = await admin.firestore()
        .collection('fcm_tokens')
        .doc(userId)
        .get();
      
      if (!tokenDoc.exists) {
        console.log(`⚠️ No FCM token found for user: ${userId}`);
        return null;
      }
      
      const tokenData = tokenDoc.data();
      const fcmToken = tokenData.token;
      const platform = tokenData.platform || 'android';
      
      console.log(`📱 Platform: ${platform}`);
      console.log(`🔑 FCM Token: ${fcmToken.substring(0, 20)}...`);
      
      // إعداد رسالة الإشعار
      const message = {
        notification: {
          title: notification.title || 'طلب اشتراك جديد',
          body: notification.body || 'لديك طلب اشتراك جديد',
        },
        data: {
          notificationId: notificationId,
          type: notification.type,
          playlistId: notification.data?.playlistId || '',
          playlistTitle: notification.data?.playlistTitle || '',
          subscriberName: notification.data?.subscriberName || '',
          subscriberPhone: notification.data?.subscriberPhone || '',
          click_action: 'FLUTTER_NOTIFICATION_CLICK', // للـ Deep Link
          route: '/teacher-subscriptions', // الصفحة المطلوب فتحها
          teacherId: userId, // لاستخدامه في التوجيه
        },
        android: {
          priority: 'high',
          notification: {
            icon: '@mipmap/ic_launcher', // ✅ أيقونة التطبيق
            color: '#2196F3', // ✅ لون أزرق (App Colors)
            sound: 'default',
            channelId: 'subscription_requests', // يجب إنشاؤه في التطبيق
            clickAction: 'FLUTTER_NOTIFICATION_CLICK',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
              category: 'SUBSCRIPTION_REQUEST',
            },
          },
          fcm_options: {
            // لو عندك لوجو على Firebase Storage أو CDN
            // image: 'https://firebasestorage.googleapis.com/.../logo.png',
          },
        },
        token: fcmToken,
      };
      
      // إرسال الإشعار
      const response = await admin.messaging().send(message);
      console.log('✅ FCM notification sent successfully:', response);
      
      // تحديث الإشعار بأنه تم إرساله
      await snap.ref.update({
        fcmSent: true,
        fcmSentAt: admin.firestore.FieldValue.serverTimestamp(),
        fcmResponse: response,
      });
      
      return { success: true, messageId: response };
      
    } catch (error) {
      console.error('❌ Error sending FCM notification:', error);
      
      // حفظ الخطأ في الإشعار للـ debugging
      await snap.ref.update({
        fcmSent: false,
        fcmError: error.message,
        fcmErrorAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      return { success: false, error: error.message };
    }
  });

/**
 * إرسال إشعار للطالب عند تفعيل الاشتراك
 * 
 * Trigger: onUpdate في playlist_subscriptions
 */
exports.sendActivationNotification = functions.firestore
  .document('playlist_subscriptions/{subscriptionId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    // التحقق من تغيير الحالة من pending إلى active
    if (before.status === 'pending' && after.status === 'active') {
      console.log('🎉 Subscription activated:', context.params.subscriptionId);
      
      const subscriberId = after.subscriberId;
      const activationCode = after.activationCode;
      
      try {
        // جلب FCM token للطالب
        const tokenDoc = await admin.firestore()
          .collection('fcm_tokens')
          .doc(subscriberId)
          .get();
        
        if (!tokenDoc.exists) {
          console.log('⚠️ No FCM token for student:', subscriberId);
          return null;
        }
        
        const fcmToken = tokenDoc.data().token;
        
        // إعداد رسالة الإشعار
        const message = {
          notification: {
            title: '✅ تم قبول طلبك!',
            body: `كود التفعيل: ${activationCode}`,
          },
          data: {
            type: 'subscription_approved',
            subscriptionId: context.params.subscriptionId,
            playlistId: after.playlistId || '',
            activationCode: activationCode || '',
            route: '/activation-code',
          },
          android: {
            priority: 'high',
            notification: {
              icon: '@mipmap/ic_launcher',
              color: '#4CAF50', // أخضر للنجاح
              sound: 'default',
              channelId: 'subscription_updates',
            },
          },
          token: fcmToken,
        };
        
        const response = await admin.messaging().send(message);
        console.log('✅ Activation notification sent:', response);
        
        return { success: true };
      } catch (error) {
        console.error('❌ Error sending activation notification:', error);
        return { success: false, error: error.message };
      }
    }
    
    return null;
  });

/**
 * إنشاء notification document عند تفعيل اشتراك (بديل)
 * هذه الطريقة تستخدم نفس النظام الموجود
 */
exports.createActivationNotification = functions.firestore
  .document('playlist_subscriptions/{subscriptionId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    if (before.status === 'pending' && after.status === 'active') {
      const activationCode = after.activationCode;
      
      // إنشاء notification document (سيُرسل FCM تلقائياً عبر دالة أخرى)
      await admin.firestore().collection('notifications').add({
        userId: after.subscriberId,
        type: 'subscription_approved',
        title: '✅ تم قبول طلبك!',
        body: `تم الموافقة على طلب اشتراكك. كود التفعيل: ${activationCode}`,
        data: {
          subscriptionId: context.params.subscriptionId,
          playlistId: after.playlistId,
          activationCode: activationCode,
        },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      console.log('📝 Activation notification created');
    }
    
    return null;
  });

/**
 * تنظيف الإشعارات القديمة (اختياري)
 * Scheduled Function تُنفذ كل يوم
 */
exports.cleanupOldNotifications = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async (context) => {
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);
    
    const snapshot = await admin.firestore()
      .collection('notifications')
      .where('createdAt', '<', thirtyDaysAgo)
      .where('isRead', '==', true)
      .get();
    
    const batch = admin.firestore().batch();
    snapshot.docs.forEach(doc => {
      batch.delete(doc.ref);
    });
    
    await batch.commit();
    console.log(`🗑️ Deleted ${snapshot.size} old notifications`);
    
    return null;
  });

/**
 * إحصائيات الإشعارات (للمدرس)
 * HTTP Callable Function
 */
exports.getNotificationStats = functions.https.onCall(async (data, context) => {
  // التحقق من authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'يجب تسجيل الدخول'
    );
  }
  
  const userId = context.auth.uid;
  
  try {
    const snapshot = await admin.firestore()
      .collection('notifications')
      .where('userId', '==', userId)
      .get();
    
    const stats = {
      total: snapshot.size,
      unread: 0,
      byType: {},
    };
    
    snapshot.forEach(doc => {
      const data = doc.data();
      if (!data.isRead) stats.unread++;
      
      const type = data.type || 'other';
      stats.byType[type] = (stats.byType[type] || 0) + 1;
    });
    
    return stats;
  } catch (error) {
    console.error('Error getting stats:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});
