import 'package:cloud_firestore/cloud_firestore.dart';
import 'live_session_model.dart';

/// مكان آخر لايف في صفحة، عشان الصفحة اللي بعدها تبدأ من عنده بالظبط.
/// بنشيل الـ DocumentSnapshot نفسه بدل ما نخزّن التاريخ، عشان الكورسور يبقى
/// دقيق بالنانوثانية (Firestore بيرجع أجزاء من الثانية التاريخ مش بيحتفظ بيها)
/// ومايتكررش ولا يتخطى عنصر.
class LiveSessionsCursor {
  final DocumentSnapshot<Map<String, dynamic>> document;

  const LiveSessionsCursor(this.document);
}

/// صفحة من اللايفات (10 افتراضيًا) + كورسور الصفحة اللي بعدها.
class LiveSessionsPage {
  final List<LiveSessionModel> items;
  final LiveSessionsCursor? next;

  const LiveSessionsPage({required this.items, this.next});

  bool get hasMore => next != null;
}
