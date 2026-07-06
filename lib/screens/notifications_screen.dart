import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../data/mock_data.dart';
import '../models/food_donation.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);
    final mockData = Provider.of<MockData>(context);
    final notifications = mockData.notifications;
    final unreadCount = notifications.where((n) => n.isUnread).length;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
      appBar: AppBar(
        backgroundColor:
            theme.isDarkMode ? AppTheme.darkGreen : AppTheme.primaryGreen,
        title: Text(lang.t('notifications'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        elevation: 0,
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () => mockData.markAllNotificationsAsRead(),
              child: Text(
                lang.t('markAllRead') ?? 'Mark all read',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          if (unreadCount > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: AppTheme.primaryGreen.withOpacity(0.08),
              child: Text(
                '$unreadCount unread notifications',
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          Expanded(
            child: notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 64,
                          color: AppTheme.textGrey.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          lang.t('noNotifications') ?? 'No notifications yet',
                          style: const TextStyle(
                            color: AppTheme.textGrey,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: notifications.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: AppTheme.getDividerColor(theme.isDarkMode),
                    ),
                    itemBuilder: (_, i) {
                      final n = notifications[i];
                      return InkWell(
                        onTap: () => mockData.markNotificationAsRead(n.id),
                        child: Container(
                          color: n.isUnread
                              ? AppTheme.primaryGreen.withOpacity(0.04)
                              : AppTheme.getCardColor(theme.isDarkMode),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Color(n.colorValue).withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                    child: Text(n.icon,
                                        style: const TextStyle(fontSize: 22))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            n.title,
                                            style: TextStyle(
                                              fontWeight: n.isUnread
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              fontSize: 14,
                                              color: AppTheme.getTextDarkColor(
                                                  theme.isDarkMode),
                                            ),
                                          ),
                                        ),
                                        if (n.isUnread)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.only(
                                                left: 8, top: 4),
                                            decoration: const BoxDecoration(
                                              color: AppTheme.primaryGreen,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      n.body,
                                      style: TextStyle(
                                        color: AppTheme.getTextGreyColor(
                                            theme.isDarkMode),
                                        fontSize: 13,
                                        height: 1.4,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      n.timeAgo,
                                      style: TextStyle(
                                        color: Color(n.colorValue),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
