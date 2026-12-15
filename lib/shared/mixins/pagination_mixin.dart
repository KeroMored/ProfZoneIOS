import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config/theme/app_colors.dart';

/// Mixin for implementing pagination on any screen
/// Usage:
/// 1. Apply mixin: `with PaginationMixin<YourWidget>`
/// 2. Call setupPagination() in initState()
/// 3. Implement buildQuery() method
/// 4. Use paginatedDocs, isLoading, hasMore in build method
mixin PaginationMixin<T extends StatefulWidget> on State<T> {
  final ScrollController scrollController = ScrollController();
  final List<DocumentSnapshot> paginatedDocs = [];
  DocumentSnapshot? lastDocument;
  bool isLoading = false;
  bool hasMore = true;
  int pageSize = 10;

  void setupPagination() {
    loadFirstPage();
    scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (scrollController.position.pixels >=
        scrollController.position.maxScrollExtent - 200) {
      if (!isLoading && hasMore) {
        loadMore();
      }
    }
  }

  /// Override this method to provide the base query
  Query<Map<String, dynamic>> buildQuery();

  Future<void> loadFirstPage() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
      paginatedDocs.clear();
      lastDocument = null;
      hasMore = true;
    });

    try {
      final query = buildQuery().limit(pageSize);
      final snapshot = await query.get();

      if (mounted) {
        setState(() {
          paginatedDocs.addAll(snapshot.docs);
          lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          hasMore = snapshot.docs.length == pageSize;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> loadMore() async {
    if (isLoading || !hasMore || lastDocument == null) return;

    setState(() => isLoading = true);

    try {
      final query = buildQuery()
          .startAfterDocument(lastDocument!)
          .limit(pageSize);

      final snapshot = await query.get();

      if (mounted) {
        setState(() {
          paginatedDocs.addAll(snapshot.docs);
          lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          hasMore = snapshot.docs.length == pageSize;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget buildPaginatedList({
    required Widget Function(DocumentSnapshot doc, int index) itemBuilder,
    Widget? emptyWidget,
    Widget? loadingWidget,
  }) {
    if (paginatedDocs.isEmpty && isLoading) {
      return loadingWidget ?? const Center(child: CircularProgressIndicator());
    }

    if (paginatedDocs.isEmpty) {
      return emptyWidget ??
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox, size: 80, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'لا توجد بيانات',
                  style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                ),
              ],
            ),
          );
    }

    return RefreshIndicator(
      onRefresh: loadFirstPage,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: paginatedDocs.length + (hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= paginatedDocs.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          return itemBuilder(paginatedDocs[index], index);
        },
      ),
    );
  }
}
