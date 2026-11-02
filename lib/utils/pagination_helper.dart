import 'package:cloud_firestore/cloud_firestore.dart';

class PaginationHelper<T> {
  static const int defaultPageSize = 20;
  
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  final int pageSize;

  PaginationHelper({this.pageSize = defaultPageSize});

  bool get hasMore => _hasMore;
  DocumentSnapshot? get lastDocument => _lastDocument;

  Future<List<T>> loadPage({
    required Query query,
    required T Function(DocumentSnapshot doc) fromSnapshot,
  }) async {
    if (!_hasMore) return [];

    var paginatedQuery = query.limit(pageSize);

    if (_lastDocument != null) {
      paginatedQuery = paginatedQuery.startAfterDocument(_lastDocument!);
    }

    final snapshot = await paginatedQuery.get();

    if (snapshot.docs.isEmpty || snapshot.docs.length < pageSize) {
      _hasMore = false;
    }

    if (snapshot.docs.isNotEmpty) {
      _lastDocument = snapshot.docs.last;
    }

    return snapshot.docs.map(fromSnapshot).toList();
  }

  void reset() {
    _lastDocument = null;
    _hasMore = true;
  }
}
