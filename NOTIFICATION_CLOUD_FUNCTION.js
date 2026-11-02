/**
 * Cloud Function لإرسال إشعارات FCM عند إضافة طلب اشتراك جديد
 * 
 * هذه الدالة تُنفذ تلقائياً عند إضافة document جديد في notifications collection
 * وترسل إشعار FCM للمدرس
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendSubscriptionNotification = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notification = snap.data();
    
    // التحقق من أن الإشعار من نوع subscription_request
    if (notification.type !== 'subscription_request') {
      console.log('Not a subscription notification, skipping');
      return null;
    }
    
    const userId = notification.userId; // المدرس
    
    try {
      // جلب FCM token للمدرس
      const tokenDoc = await admin.firestore()
        .collection('fcm_tokens')
        .doc(userId)
        .get();
      
      if (!tokenDoc.exists) {
        console.log(`No FCM token found for user: ${userId}`);
        return null;
      }
      
      const fcmToken = tokenDoc.data().token;
      
      // إعداد الإشعار
      const message = {
        notification: {
          title: notification.title,
          body: notification.body,
          imageUrl: 'https://your-app-logo-url.com/logo.png', // ✅ لوجو التطبيق
        },
        data: {
          type: notification.type,
          playlistId: notification.data.playlistId || '',
          playlistTitle: notification.data.playlistTitle || '',
          subscriberName: notification.data.subscriberName || '',
          subscriberPhone: notification.data.subscriberPhone || '',
          click_action: 'FLUTTER_NOTIFICATION_CLICK', // للـ Deep Link
          route: '/teacher-subscriptions', // الصفحة المطلوب فتحها
        },
        android: {
          priority: 'high',
          notification: {
            icon: '@mipmap/ic_launcher', // ✅ أيقونة التطبيق
            color: '#2196F3',
            sound: 'default',
            channelId: 'subscription_requests',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
        token: fcmToken,
      };
      
      // إرسال الإشعار
      const response = await admin.messaging().send(message);
      console.log('✅ Notification sent successfully:', response);
      
      return response;
    } catch (error) {
      console.error('❌ Error sending notification:', error);
      return null;
    }
  });

/**
 * دالة بديلة: إرسال إشعار عبر Topic
 * استخدم هذه إذا كنت تريد إرسال إشعار لكل المدرسين دفعة واحدة
 */
exports.sendSubscriptionNotificationViaTopicبدل = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notification = snap.data();
    
    if (notification.type !== 'subscription_request') {
      return null;
    }
    
    const userId = notification.userId;
    
    try {
      // إرسال عبر Topic: teacher_{userId}
      const message = {
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: {
          type: notification.type,
          ...notification.data,
          route: '/teacher-subscriptions',
        },
        topic: `teacher_${userId}`,
      };
      
      const response = await admin.messaging().send(message);
      console.log('✅ Topic notification sent:', response);
      
      return response;
    } catch (error) {
      console.error('❌ Error:', error);
      return null;
    }
  });
