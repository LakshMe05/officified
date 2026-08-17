import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'notification_model.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.deepPurple.shade800,
              Colors.blueAccent.shade700,
            ],
          ),
        ),
        child: _buildMainContent(),
      ),
    );
  }

  Widget _buildMainContent() {
    return Consumer<NotificationProvider>(
      builder: (context, provider, _) {
        return CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 200,
              floating: true,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: const Text('Notifications',
                    style: TextStyle(color: Colors.white)),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.deepPurple.shade800.withOpacity(0.8),
                        Colors.blueAccent.shade700.withOpacity(0.8),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.notifications_active,
                        size: 64, color: Colors.white),
                  ),
                ),
              ),
              actions: [
                if (provider.notifications.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.done_all, color: Colors.white),
                    onPressed: () => provider.markAllAsRead(),
                  ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: provider.refreshNotifications,
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: _buildNotificationCount(provider),
            ),
            provider.isLoading
                ? SliverToBoxAdapter(child: _ShimmerLoading())
                : provider.notifications.isEmpty
                    ? SliverFillRemaining(child: _EmptyState())
                    : _NotificationList(animationController: _animationController),
            if (provider.isStaff)
              const SliverToBoxAdapter(child: _SendNotificationSection()),
          ],
        );
      },
    );
  }

  Widget _buildNotificationCount(NotificationProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${provider.unreadCount} Unread',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationList extends StatelessWidget {
  final AnimationController animationController;

  const _NotificationList({required this.animationController});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, _) {
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final notification = provider.notifications[index];
              return _NotificationItem(
                notification: notification,
                animation: CurvedAnimation(
                  parent: animationController,
                  curve: Interval(
                    0.1 * index,
                    1.0,
                    curve: Curves.fastOutSlowIn,
                  ),
                ),
              );
            },
            childCount: provider.notifications.length,
          ),
        );
      },
    );
  }
}

class _NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final Animation<double> animation;

  const _NotificationItem({
    required this.notification,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return FadeTransition(
          opacity: animation,
          child: Transform.translate(
            offset: Offset(0, 50 * (1 - animation.value)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Dismissible(
          key: Key(notification.id),
          direction: DismissDirection.endToStart,
          background: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: Colors.redAccent,
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Icon(Icons.delete_forever, color: Colors.white),
          ),
          onDismissed: (_) {
            Provider.of<NotificationProvider>(context, listen: false)
                .deleteNotification(notification.id);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Notification deleted')),
            );
          },
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15)),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => _showDetails(context, notification),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _StatusIndicator(isRead: notification.isRead),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: notification.isRead 
                                  ? Colors.grey.shade600 
                                  : Colors.deepPurple,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            notification.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDateTime(notification.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!notification.isRead)
                      IconButton(
                        icon: const Icon(Icons.mark_email_read),
                        color: Colors.deepPurple,
                        onPressed: () => Provider.of<NotificationProvider>(
                          context, 
                          listen: false,
                        ).markAsRead(notification.id),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showDetails(BuildContext context, NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(notification.message),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.bottomRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  final bool isRead;

  const _StatusIndicator({required this.isRead});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: isRead ? Colors.grey : Colors.deepPurple,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _ShimmerLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: List.generate(
            5,
            (index) => Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              height: 100,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off, size: 64, color: Colors.white),
          SizedBox(height: 20),
          Text(
            'No notifications yet',
            style: TextStyle(fontSize: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _SendNotificationSection extends StatefulWidget {
  const _SendNotificationSection();

  @override
  State<_SendNotificationSection> createState() => _SendNotificationSectionState();
}

class _SendNotificationSectionState extends State<_SendNotificationSection> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _selectedTarget = 'all';
  String _customUserId = '';

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Send Notification',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                _buildTargetDropdown(),
                if (_selectedTarget == 'custom') _buildCustomUserIdField(),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Title',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.title),
                  ),
                  validator: (value) =>
                      value!.isEmpty ? 'Please enter a title' : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    labelText: 'Message',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.message),
                  ),
                  maxLines: 3,
                  validator: (value) =>
                      value!.isEmpty ? 'Please enter a message' : null,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                      backgroundColor: Colors.deepPurple,
                    ),
                    onPressed: () => _sendNotification(context),
                    child: const Text(
                      'Send Notification',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTargetDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedTarget,
      decoration: InputDecoration(
        labelText: 'Send to',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All Users')),
        DropdownMenuItem(value: 'staff', child: Text('Staff Only')),
        DropdownMenuItem(value: 'student', child: Text('Students Only')),
        DropdownMenuItem(value: 'faculty', child: Text('Faculties Only')),
        DropdownMenuItem(value: 'parent', child: Text('Parents Only')),
        DropdownMenuItem(value: 'custom', child: Text('Specific User')),
      ],
      onChanged: (value) => setState(() => _selectedTarget = value!),
    );
  }

  Widget _buildCustomUserIdField() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TextFormField(
        decoration: InputDecoration(
          labelText: 'User ID',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          prefixIcon: const Icon(Icons.person),
        ),
        validator: (value) =>
            value!.isEmpty ? 'Please enter a user ID' : null,
        onChanged: (value) => _customUserId = value,
      ),
    );
  }

  void _sendNotification(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      final provider = Provider.of<NotificationProvider>(context, listen: false);
      try {
        if (_selectedTarget == 'custom') {
          provider.sendNotification(
            targetUserId: _customUserId,
            title: _titleController.text,
            message: _messageController.text,
          );
        } else {
          provider.sendNotification(
            userGroup: _selectedTarget,
            title: _titleController.text,
            message: _messageController.text,
          );
        }
        _titleController.clear();
        _messageController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification sent successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}