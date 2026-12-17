import 'package:flutter/material.dart';

class NotificationAction extends StatelessWidget {
  const NotificationAction({
    super.key,
    required this.unreadCount,
    required this.onPressed,
  });

  final int unreadCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: unreadCount > 0
        ? 'Notifications, $unreadCount unread'
        : 'Notifications',
    onPressed: onPressed,
    icon: Badge.count(
      count: unreadCount,
      isLabelVisible: unreadCount > 0,
      child: const Icon(Icons.notifications_none_rounded),
    ),
  );
}
