// ignore_for_file: avoid_print, use_super_parameters, deprecated_member_use, sort_child_properties_last

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/playlist_subscription_model.dart';

/// شاشة إدارة اشتراكات الفيديوهات للمدرس
class TeacherSubscriptionsScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherSubscriptionsScreen({
    Key? key,
    required this.teacherId,
    required this.teacherName,
  }) : super(key: key);

  @override
  State<TeacherSubscriptionsScreen> createState() =>
      _TeacherSubscriptionsScreenState();
}

class _TeacherSubscriptionsScreenState
    extends State<TeacherSubscriptionsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          'اشتراكات الفيديوهات',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(
              icon: Icon(Icons.pending_actions),
              text: 'قيد المراجعة',
            ),
            Tab(
              icon: Icon(Icons.check_circle),
              text: 'نشط',
            ),
            Tab(
              icon: Icon(Icons.block),
              text: 'موقوف',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SubscriptionsList(
            teacherId: widget.teacherId,
            status: SubscriptionStatus.pending,
            key: const ValueKey('pending'),
          ),
          _SubscriptionsList(
            teacherId: widget.teacherId,
            status: SubscriptionStatus.active,
            key: const ValueKey('active'),
          ),
          _SubscriptionsList(
            teacherId: widget.teacherId,
            status: SubscriptionStatus.disabled,
            key: const ValueKey('disabled'),
          ),
        ],
      ),
    );
  }
}

/// قائمة الاشتراكات حسب الحالة مع Pagination + Lazy Loading
class _SubscriptionsList extends StatefulWidget {
  final String teacherId;
  final SubscriptionStatus status;

  const _SubscriptionsList({
    Key? key,
    required this.teacherId,
    required this.status,
  }) : super(key: key);

  @override
  State<_SubscriptionsList> createState() => _SubscriptionsListState();
}

class _SubscriptionsListState extends State<_SubscriptionsList>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final List<PlaylistSubscriptionModel> _subscriptions = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10; // ✅ عدد العناصر في كل صفحة

  @override
  bool get wantKeepAlive => true; // ✅ Keep state when switching tabs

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
      // قرب نهاية القائمة - حمّل المزيد
      if (!_isLoading && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadFirstPage() async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
      _subscriptions.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('playlist_subscriptions')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('status', isEqualTo: widget.status.name)
          .orderBy('submittedAt', descending: true) // ✅ Fixed: submittedAt instead of createdAt
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _subscriptions.addAll(
            snapshot.docs.map((doc) => PlaylistSubscriptionModel.fromFirestore(doc)).toList(),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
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
          .collection('playlist_subscriptions')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('status', isEqualTo: widget.status.name)
          .orderBy('submittedAt', descending: true) // ✅ Fixed: submittedAt instead of createdAt
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _subscriptions.addAll(
            snapshot.docs.map((doc) => PlaylistSubscriptionModel.fromFirestore(doc)).toList(),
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
    super.build(context); // ✅ Required for AutomaticKeepAliveClientMixin

    // Initial loading state
    if (_subscriptions.isEmpty && _isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // Empty state
    if (_subscriptions.isEmpty && !_isLoading) {
      return Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getEmptyIcon(),
                  size: 80,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  _getEmptyMessage(),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Refresh FAB
          Positioned(
            bottom: 16,
            left: 16,
            child: FloatingActionButton(
              onPressed: _refresh,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.refresh, color: Colors.white),
              heroTag: 'refresh_${widget.status.name}',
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
            padding: const EdgeInsets.all(12),
            itemCount: _subscriptions.length + (_hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _subscriptions.length) {
                // Loading indicator at bottom
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final subscription = _subscriptions[index];
              return _SubscriptionCard(
                subscription: subscription,
                onTap: () => _showSubscriptionDetails(subscription),
              );
            },
          ),
        ),
        // Floating Action Button for Refresh
        Positioned(
          bottom: 16,
          left: 16,
          child: FloatingActionButton(
            onPressed: _isLoading ? null : _refresh,
            backgroundColor: _isLoading ? Colors.grey : AppColors.primary,
            heroTag: 'refresh_${widget.status.name}',
            child: _isLoading 
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.refresh, color: Colors.white), // Unique tag per tab
          ),
        ),
      ],
    );
  }

  void _showSubscriptionDetails(
    PlaylistSubscriptionModel subscription,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _SubscriptionDetailsSheet(
        subscription: subscription,
        onUpdate: _refresh, // ✅ Refresh after update
      ),
    );
  }

  IconData _getEmptyIcon() {
    switch (widget.status) {
      case SubscriptionStatus.pending:
        return Icons.inbox_outlined;
      case SubscriptionStatus.active:
        return Icons.check_circle_outline;
      case SubscriptionStatus.disabled:
        return Icons.block_outlined;
      case SubscriptionStatus.rejected:
        return Icons.cancel_outlined;
    }
  }

  String _getEmptyMessage() {
    switch (widget.status) {
      case SubscriptionStatus.pending:
        return 'لا توجد طلبات قيد المراجعة';
      case SubscriptionStatus.active:
        return 'لا توجد اشتراكات نشطة';
      case SubscriptionStatus.disabled:
        return 'لا توجد اشتراكات موقوفة';
      case SubscriptionStatus.rejected:
        return 'لا توجد طلبات مرفوضة';
    }
  }
}


/// بطاقة الاشتراك
class _SubscriptionCard extends StatelessWidget {
  final PlaylistSubscriptionModel subscription;
  final VoidCallback onTap;

  const _SubscriptionCard({
    required this.subscription,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _getStatusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getStatusIcon(),
                      color: _getStatusColor(),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subscription.subscriberName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subscription.subscriberPhone,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (subscription.status == SubscriptionStatus.active)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green[300]!),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.vpn_key, size: 12, color: Colors.green[700]),
                          const SizedBox(width: 4),
                          Text(
                            subscription.activationCode ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.green[700],
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.video_library, size: 16, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            subscription.playlistTitle,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[800],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.attach_money, size: 16, color: Colors.orange[700]),
                            Text(
                              '${subscription.price.toStringAsFixed(0)} ج.م',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange[700],
                              ),
                            ),
                          ],
                        ),
                        Text(
                          _getTimeAgo(subscription.submittedAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (subscription.deviceModel != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.phone_android, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      subscription.deviceModel!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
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

  Color _getStatusColor() {
    switch (subscription.status) {
      case SubscriptionStatus.pending:
        return Colors.orange;
      case SubscriptionStatus.active:
        return Colors.green;
      case SubscriptionStatus.disabled:
        return Colors.red;
      case SubscriptionStatus.rejected:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon() {
    switch (subscription.status) {
      case SubscriptionStatus.pending:
        return Icons.pending_actions;
      case SubscriptionStatus.active:
        return Icons.check_circle;
      case SubscriptionStatus.disabled:
        return Icons.block;
      case SubscriptionStatus.rejected:
        return Icons.cancel;
    }
  }

  String _getTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 0) {
      return 'منذ ${diff.inDays} يوم';
    } else if (diff.inHours > 0) {
      return 'منذ ${diff.inHours} ساعة';
    } else if (diff.inMinutes > 0) {
      return 'منذ ${diff.inMinutes} دقيقة';
    } else {
      return 'الآن';
    }
  }
}

/// شيت تفاصيل الاشتراك
class _SubscriptionDetailsSheet extends StatefulWidget {
  final PlaylistSubscriptionModel subscription;
  final VoidCallback? onUpdate; // ✅ Callback to refresh list

  const _SubscriptionDetailsSheet({
    required this.subscription,
    this.onUpdate,
  });

  @override
  State<_SubscriptionDetailsSheet> createState() =>
      _SubscriptionDetailsSheetState();
}

class _SubscriptionDetailsSheetState extends State<_SubscriptionDetailsSheet> {
  bool _isProcessing = false;

  /// توليد كود تفعيل عشوائي (8 أحرف/أرقام)
  String _generateActivationCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(8, (index) => chars[random.nextInt(chars.length)]).join();
  }

  Future<void> _approveSubscription() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final code = _generateActivationCode();

      await FirebaseFirestore.instance
          .collection('playlist_subscriptions')
          .doc(widget.subscription.id)
          .update({
        'status': 'active',
        'isActive': true,
        'activationCode': code,
        'approvedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context);
        widget.onUpdate?.call(); // ✅ Refresh list
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم الموافقة! كود التفعيل: $code'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'نسخ',
              textColor: Colors.white,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _rejectSubscription() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('playlist_subscriptions')
          .doc(widget.subscription.id)
          .update({
        'status': 'rejected',
        'isActive': false,
      });

      if (mounted) {
        Navigator.pop(context);
        widget.onUpdate?.call(); // ✅ Refresh list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم رفض الطلب'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _toggleActivation() async {
    final newStatus = widget.subscription.isActive ? 'disabled' : 'active';

    setState(() {
      _isProcessing = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('playlist_subscriptions')
          .doc(widget.subscription.id)
          .update({
        'status': newStatus,
        'isActive': !widget.subscription.isActive,
      });

      if (mounted) {
        Navigator.pop(context);
        widget.onUpdate?.call(); // ✅ Refresh list
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.subscription.isActive ? 'تم إيقاف الاشتراك' : 'تم تفعيل الاشتراك',
            ),
            backgroundColor: widget.subscription.isActive ? Colors.orange : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: AppColors.primary,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.subscription.subscriberName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.phone, size: 14),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        widget.subscription.subscriberPhone,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ),
                                    // WhatsApp Button
                                    IconButton(
                                      onPressed: () => _openWhatsApp(context, widget.subscription.subscriberPhone),
                                      icon: Icon(FontAwesomeIcons.whatsapp.data, color: Colors.green, size: 20),
                                      tooltip: 'فتح واتساب',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Playlist Info
                      _InfoSection(
                        icon: Icons.video_library,
                        title: 'البلاي ليست',
                        child: Text(
                          widget.subscription.playlistTitle,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Price
                      _InfoSection(
                        icon: Icons.attach_money,
                        title: 'المبلغ',
                        child: Text(
                          '${widget.subscription.price.toStringAsFixed(0)} جنيه',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Activation Code (if exists) - Before Receipt
                      if (widget.subscription.activationCode != null) ...[
                        _InfoSection(
                          icon: Icons.vpn_key,
                          title: 'كود التفعيل',
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green[300]!),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  widget.subscription.activationCode!,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'monospace',
                                    letterSpacing: 2,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: widget.subscription.activationCode!),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم نسخ الكود'),
                                        backgroundColor: Colors.green,
                                        duration: Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy, color: Colors.green),
                                  tooltip: 'نسخ الكود',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Receipt Image
                      _InfoSection(
                        icon: Icons.receipt,
                        title: 'إيصال الدفع',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: widget.subscription.paymentReceiptUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              height: 300,
                              color: Colors.grey[200],
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              height: 300,
                              color: Colors.grey[200],
                              child: const Icon(Icons.error),
                            ),
                          ),
                        ),
                      ),

                      if (widget.subscription.deviceModel != null) ...[
                        const SizedBox(height: 16),
                        _InfoSection(
                          icon: Icons.phone_android,
                          title: 'الجهاز المفعّل',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.subscription.deviceModel!,
                                style: const TextStyle(fontSize: 16),
                              ),
                              if (widget.subscription.deviceOS != null)
                                Text(
                                  widget.subscription.deviceOS!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Actions
                      if (widget.subscription.status == SubscriptionStatus.pending) ...[
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _isProcessing ? null : _approveSubscription,
                                icon: const Icon(Icons.check),
                                label: const Text('موافقة'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isProcessing ? null : _rejectSubscription,
                                icon: const Icon(Icons.close),
                                label: const Text('رفض'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else if (widget.subscription.status == SubscriptionStatus.active ||
                          widget.subscription.status == SubscriptionStatus.disabled) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isProcessing ? null : _toggleActivation,
                            icon: Icon(
                              widget.subscription.isActive ? Icons.block : Icons.check_circle,
                            ),
                            label: Text(
                              widget.subscription.isActive ? 'إيقاف الاشتراك' : 'تفعيل الاشتراك',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  widget.subscription.isActive ? Colors.orange : Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openWhatsApp(BuildContext context, String phoneNumber) async {
    // Remove all non-digit characters except +
    String normalized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '').trim();
    
    // Remove + if exists to work with digits only
    normalized = normalized.replaceAll('+', '');
    
    // Check if number starts with country code
    // If starts with 00, replace with nothing (we'll add + later)
    if (normalized.startsWith('00')) {
      normalized = normalized.substring(2);
    }
    
    // If number starts with 0 (local format), assume it's Egyptian and add 20
    if (normalized.startsWith('0')) {
      normalized = '20${normalized.substring(1)}';
    }
    
    // If number doesn't start with country code, assume Egyptian
    if (!normalized.startsWith('20') && normalized.length == 10) {
      normalized = '20$normalized';
    }
    
    if (normalized.isEmpty || normalized.length < 10) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('رقم الهاتف غير صحيح')),
        );
      }
      return;
    }
    
    final uri = Uri.parse('https://wa.me/$normalized');
    
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح واتساب')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: ${e.toString()}')),
        );
      }
    }
  }
}

/// قسم معلومات
class _InfoSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _InfoSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

