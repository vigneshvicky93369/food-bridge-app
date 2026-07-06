import 'package:flutter/material.dart';
import '../models/food_donation.dart';
import '../theme/app_theme.dart';

class MockData extends ChangeNotifier {
  static final MockData _instance = MockData._internal();
  factory MockData() => _instance;
  MockData._internal();

  static String _appMode = 'donor';

  String get appMode => _appMode;

  void setAppMode(String mode) {
    _appMode = mode;
    notifyListeners();
  }

  static final List<UserProfile> users = [
    UserProfile(
      name: 'Test Donor',
      email: 'test@foodbridge.in',
      phone: '+91 87654 32109',
      role: 'donor',
      avatarInitials: 'TD',
      donationCount: 5,
      receivedCount: 0,
      impactScore: 4.2,
      location: 'Chennai, Tamil Nadu',
    ),
    UserProfile(
      name: 'Test Receiver',
      email: 'receiver@foodbridge.in',
      phone: '+91 76543 21098',
      role: 'receiver',
      avatarInitials: 'TR',
      donationCount: 0,
      receivedCount: 8,
      impactScore: 4.5,
      location: 'Chennai, Tamil Nadu',
    ),
  ];

  static int _currentUserIndex = 0;

  static UserProfile get currentUser => users[_currentUserIndex];

  void switchToNextUser() {
    _currentUserIndex = (_currentUserIndex + 1) % users.length;
    notifyListeners();
  }

  void updateCurrentUserProfile(UserProfile updatedUser) {
    users[_currentUserIndex] = updatedUser;
    notifyListeners();
  }

  final List<FoodDonation> _donations = [];

  final List<String> _claimedDonationIds = [];

  final List<NotificationModel> _notifications = [
    NotificationModel(
      id: '1',
      icon: '⚡',
      colorValue: AppTheme.accentOrange.value,
      title: 'Urgent: Rice & Dal expiring soon!',
      body:
          'Priya S. posted 5 servings near Anna Nagar. Claim before 6 PM today!',
      time: DateTime.now().subtract(const Duration(minutes: 5)),
      isUnread: true,
    ),
    NotificationModel(
      id: '2',
      icon: '✅',
      colorValue: AppTheme.primaryGreen.value,
      title: 'Your donation was claimed!',
      body:
          'Someone claimed your "Vegetable Biryani" donation. Great job making a difference!',
      time: DateTime.now().subtract(const Duration(hours: 1)),
      isUnread: true,
    ),
    NotificationModel(
      id: '3',
      icon: '🍞',
      colorValue: Colors.orange.value,
      title: 'New food near you',
      body: 'Raja Bakery donated 20 fresh breads in T. Nagar. Available now!',
      time: DateTime.now().subtract(const Duration(hours: 2)),
      isUnread: true,
    ),
    NotificationModel(
      id: '4',
      icon: '🏆',
      colorValue: Colors.amber.value,
      title: 'You\'re in the Top 5!',
      body:
          'You\'ve made 12 donations this month. Keep it up to reach the top 3!',
      time: DateTime.now().subtract(const Duration(days: 1)),
      isUnread: false,
    ),
    NotificationModel(
      id: '5',
      icon: '💚',
      colorValue: AppTheme.primaryGreen.value,
      title: 'Impact Milestone!',
      body:
          'Food Bridge has served 1,248 meals! You contributed to 12 of them.',
      time: DateTime.now().subtract(const Duration(days: 1)),
      isUnread: false,
    ),
    NotificationModel(
      id: '6',
      icon: '📍',
      colorValue: Colors.blue.value,
      title: 'Food available 0.5km away',
      body: 'Lakshmi Tiffins posted Idli & Sambar (8 servings) near Mylapore.',
      time: DateTime.now().subtract(const Duration(days: 2)),
      isUnread: false,
    ),
  ];

  List<FoodDonation> get donations =>
      _donations.where((d) => d.status != 'collected').toList();
  List<FoodDonation> get allDonations => _donations;
  List<NotificationModel> get notifications => _notifications;

  static final List<ImpactStat> impactStats = const [
    ImpactStat(label: 'Meals Shared', value: '1,248', icon: '🍱'),
    ImpactStat(label: 'Families Helped', value: '312', icon: '👨‍👩‍👧'),
    ImpactStat(label: 'KG Waste Saved', value: '624', icon: '🌱'),
    ImpactStat(label: 'Active Donors', value: '89', icon: '❤️'),
  ];

  static const List<String> categories = [
    'All',
    'Urgent',
    'Cooked Food',
    'Bakery',
    'Fruits',
    'Vegetables',
    'Groceries',
    'Snacks',
  ];

  void acceptFood(String donationId, String receiverName) {
    final index = _donations.indexWhere((d) => d.id == donationId);
    if (index != -1 && _donations[index].status == 'available') {
      _donations[index].status = 'accepted';
      _donations[index].receiverName = receiverName;
      notifyListeners();
    }
  }

  void markAsCollected(String donationId) {
    final index = _donations.indexWhere((d) => d.id == donationId);
    if (index != -1 && _donations[index].status == 'accepted') {
      _donations[index].status = 'collected';
      notifyListeners();
    }
  }

  void addDonation(FoodDonation donation) {
    _donations.insert(0, donation);
    notifyListeners();
  }

  void addNotification(NotificationModel notification) {
    _notifications.insert(0, notification);
    notifyListeners();
  }

  void markNotificationAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index].isUnread = false;
      notifyListeners();
    }
  }

  void markAllNotificationsAsRead() {
    for (var n in _notifications) {
      n.isUnread = false;
    }
    notifyListeners();
  }
}
