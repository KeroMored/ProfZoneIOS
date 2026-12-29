import 'package:cloud_functions/cloud_functions.dart';

/// إشعار واحد زي ما الـ Cloud Function بترجّعه.
///
/// [kind] بيكون:
/// - `broadcast`: بث من مدرس (لكل الطلبة أو لطلاب مدرس معيّن)
/// - `personal`: إشعار في صندوق الطالب نفسه (زي الترحيب)
class StudentNotificationItem {
  final String id;
  final String kind;
  final String senderName;
  final String title;
  final String body;
  final DateTime? date;
  final bool? isRead;

  const StudentNotificationItem({
    required this.id,
    required this.kind,
    required this.senderName,
    required this.title,
    required this.body,
    this.date,
    this.isRead,
  });

  bool get isBroadcast => kind == 'broadcast';

  factory StudentNotificationItem.fromMap(Map<String, dynamic> map) {
    final millis = map['dateMillis'];
    return StudentNotificationItem(
      id: (map['id'] ?? '').toString(),
      kind: (map['kind'] ?? 'broadcast').toString(),
      senderName: (map['senderName'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      body: (map['body'] ?? '').toString(),
      date: millis is int ? DateTime.fromMillisecondsSinceEpoch(millis) : null,
      isRead: map['isRead'] is bool ? map['isRead'] as bool : null,
    );
  }
}

/// صفحة من الإشعارات + هل فيه صفحة بعدها.
class StudentNotificationsPage {
  final List<StudentNotificationItem> items;
  final bool hasMore;
  final int? nextBefore;

  const StudentNotificationsPage({
    required this.items,
    required this.hasMore,
    this.nextBefore,
  });
}

/// بتكلّم Cloud Function `getStudentNotifications` اللي بتحدد بنفسها
/// إشعارات الطالب (بث مدرسينه + الكل + صندوقه الشخصي).
class StudentNotificationsDataSource {
  Future<StudentNotificationsPage> fetch({
    int limit = 15,
    int? beforeMillis,
  }) async {
    final callable =
        FirebaseFunctions.instance.httpsCallable('getStudentNotifications');

    final response = await callable.call<Map<String, dynamic>>({
      'limit': limit,
      if (beforeMillis != null) 'before': beforeMillis,
    });

    final data = Map<String, dynamic>.from(response.data as Map);
    final rawItems = (data['items'] as List?) ?? const [];

    final items = rawItems
        .whereType<Map>()
        .map((item) =>
            StudentNotificationItem.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final nextBefore = data['nextBefore'];

    return StudentNotificationsPage(
      items: items,
      hasMore: data['hasMore'] == true,
      nextBefore: nextBefore is int ? nextBefore : null,
    );
  }
}
