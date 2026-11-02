// ignore_for_file: avoid_print, sort_child_properties_last

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../data/models/notification_model.dart';
import 'send_notification_screen.dart';
import '../../../playlists/presentation/screens/teacher_subscriptions_screen.dart';

class TeacherNotificationsScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherNotificationsScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherNotificationsScreen> createState() => _TeacherNotificationsScreenState();
}

class _TeacherNotificationsScreenState extends State<TeacherNotificationsScreen> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        backgroundColor: const Color(0xFFec8345),
        elevation: 0,
        title: Text(
          'الإشعارات',
          style: TextStyle(
            fontSize: context.isMobile ? context.f(5) : context.f(4.5),
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          tabs: const [
            Tab(
              icon: Icon(Icons.inbox),
              text: 'الواردة',
            ),
            Tab(
              icon: Icon(Icons.send),
              text: 'المُرسلة',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: الواردة (Received Notifications)
          _ReceivedNotificationsList(
            teacherId: widget.teacherId,
            teacherName: widget.teacherName,
          ),
          
          // Tab 2: المُرسلة (Sent Notifications)
          _SentNotificationsList(
            teacherId: widget.teacherId,
            teacherName: widget.teacherName,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToSendScreen(context),
        backgroundColor: const Color(0xFFec8345),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'إشعار جديد',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _navigateToSendScreen(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SendNotificationScreen(
          teacherId: widget.teacherId,
          teacherName: widget.teacherName,
        ),
      ),
    );

    // Stream will auto-refresh
    if (result == true) {
      // Success
    }
  }
}

// ===== Received Notifications List =====
class _ReceivedNotificationsList extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const _ReceivedNotificationsList({
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<_ReceivedNotificationsList> createState() => _ReceivedNotificationsListState();
}

class _ReceivedNotificationsListState extends State<_ReceivedNotificationsList>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final List<DocumentSnapshot> _notifications = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10; // ✅ Pagination: 10 items per page

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadFirstPage() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _notifications.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: widget.teacherId)
          .orderBy('createdAt', descending: true)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _notifications.addAll(snapshot.docs);
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      print('Error loading first page: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: widget.teacherId)
          .orderBy('createdAt', descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _notifications.addAll(snapshot.docs);
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      print('Error loading more: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _refresh() async {
    await _loadFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    if (_notifications.isEmpty && !_isLoading) {
      return Stack(
        children: [
          _buildEmptyState(
            icon: Icons.inbox,
            title: 'لا توجد إشعارات واردة',
            subtitle: 'ستظهر هنا الإشعارات الواردة إليك',
          ),
          // Refresh FAB for empty state
          Positioned(
            bottom: 16,
            left: 16,
            child: FloatingActionButton(
              onPressed: _refresh,
              backgroundColor: const Color(0xFFec8345),
              child: const Icon(Icons.refresh, color: Colors.white),
              heroTag: 'refresh_received',
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _notifications.length + (_hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _notifications.length) {
                // Loading indicator at bottom
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final doc = _notifications[index];
              return _buildReceivedNotificationCard(context, doc);
            },
          ),
        ),
        // Floating Action Button for Refresh
        Positioned(
          bottom: 16,
          left: 16,
          child: FloatingActionButton(
            onPressed: _isLoading ? null : _refresh,
            backgroundColor: _isLoading ? Colors.grey : const Color(0xFFec8345),
            child: _isLoading 
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.refresh, color: Colors.white),
            heroTag: 'refresh_received',
          ),
        ),
      ],
    );
  }

  Widget _buildReceivedNotificationCard(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final type = data['type'] ?? '';
    final title = data['title'] ?? 'إشعار';
    final body = data['body'] ?? '';
    final isRead = data['isRead'] ?? false;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final dateFormat = DateFormat('dd/MM/yyyy - hh:mm a', 'ar');

    // Get notification icon and color based on type
    IconData icon;
    Color iconColor;
    
    switch (type) {
      case 'subscription_request':
        icon = Icons.video_library;
        iconColor = Colors.orange;
        break;
      case 'group_booking':
        icon = Icons.group;
        iconColor = Colors.blue;
        break;
      case 'payment':
        icon = Icons.attach_money;
        iconColor = Colors.green;
        break;
      default:
        icon = Icons.notifications_active;
        iconColor = const Color(0xFFec8345);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isRead ? Colors.white : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isRead ? Colors.grey.shade200 : Colors.blue.shade200,
          width: isRead ? 1 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _handleNotificationTap(context, doc),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          iconColor.withValues(alpha: 0.2),
                          iconColor.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: iconColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dateFormat.format(createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isRead)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // Body
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  body,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey[800],
                    height: 1.5,
                  ),
                ),
              ),

              // Action hint
              if (type == 'subscription_request') ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'اضغط للمعاينة',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_back_ios,
                      size: 12,
                      color: Colors.grey[600],
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _handleNotificationTap(BuildContext context, DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final type = data['type'] ?? '';
    final isRead = data['isRead'] ?? false;

    // Mark as read
    if (!isRead) {
      try {
        await doc.reference.update({'isRead': true});
      } catch (e) {
        print('Error marking notification as read: $e');
      }
    }

    // Navigate based on type
    if (type == 'subscription_request') {
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TeacherSubscriptionsScreen(
              teacherId: widget.teacherId,
              teacherName: widget.teacherName,
            ),
          ),
        );
      }
    }
    // يمكن إضافة أنواع أخرى هنا لاحقاً
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

}

// ===== Sent Notifications List =====
class _SentNotificationsList extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const _SentNotificationsList({
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<_SentNotificationsList> createState() => _SentNotificationsListState();
}

class _SentNotificationsListState extends State<_SentNotificationsList>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final List<NotificationModel> _notifications = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10; // ✅ Pagination: 10 items per page

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadFirstPage() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _notifications.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('notifications')
          .where('senderId', isEqualTo: widget.teacherId)
          .orderBy('sentAt', descending: true)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _notifications.addAll(
            snapshot.docs.map((doc) => NotificationModel.fromFirestore(doc)).toList(),
          );
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      print('Error loading first page: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('notifications')
          .where('senderId', isEqualTo: widget.teacherId)
          .orderBy('sentAt', descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _notifications.addAll(
            snapshot.docs.map((doc) => NotificationModel.fromFirestore(doc)).toList(),
          );
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      print('Error loading more: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _refresh() async {
    await _loadFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    if (_notifications.isEmpty && !_isLoading) {
      return Stack(
        children: [
          _buildEmptyState(
            icon: Icons.send,
            title: 'لا توجد إشعارات مُرسلة',
            subtitle: 'اضغط على زر "إشعار جديد" لإرسال إشعار',
          ),
          // Refresh FAB for empty state
          Positioned(
            bottom: 16,
            left: 16,
            child: FloatingActionButton(
              onPressed: _refresh,
              backgroundColor: const Color(0xFFec8345),
              child: const Icon(Icons.refresh, color: Colors.white),
              heroTag: 'refresh_sent',
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _notifications.length + (_hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _notifications.length) {
                // Loading indicator at bottom
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final notification = _notifications[index];
              return _buildSentNotificationCard(context, notification);
            },
          ),
        ),
        // Floating Action Button for Refresh
        Positioned(
          bottom: 16,
          left: 16,
          child: FloatingActionButton(
            onPressed: _isLoading ? null : _refresh,
            backgroundColor: _isLoading ? Colors.grey : const Color(0xFFec8345),
            child: _isLoading 
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.refresh, color: Colors.white),
            heroTag: 'refresh_sent',
          ),
        ),
      ],
    );
  }

  Widget _buildSentNotificationCard(BuildContext context, NotificationModel notification) {
    final dateFormat = DateFormat('dd/MM/yyyy - hh:mm a', 'ar');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFec8345).withValues(alpha: 0.2),
                        const Color(0xFFec8345).withValues(alpha: 0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.notifications_active,
                    color: Color(0xFFec8345),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.targetType == 'my_students'
                            ? 'طلابي'
                            : 'جميع المستخدمين',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateFormat.format(notification.sentAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                // Recipient count badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.people,
                        size: 16,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${notification.recipientCount}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Body
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                notification.body,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[800],
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

}

