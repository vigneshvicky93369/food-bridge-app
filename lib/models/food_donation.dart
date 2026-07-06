class FoodDonation {
  final String id;
  final String title;
  final String description;
  final String category;
  final int quantity;
  final String unit;
  final String expiryDate;
  final String location;
  final String donorName;
  final String donorAvatar;
  final String imageUrl;
  final DateTime postedTime;
  final bool isUrgent;
  bool isBookmarked;
  String status; // 'available', 'accepted', 'collected'
  String? receiverName; // Who accepted it
  String? receiverUid;
  String? receiverTrustName;
  String? receiverEmail;
  String? receiverPhone;
  String? receiverContactPerson;
  String? receiverAddress;
  final String donorUid;
  final String donorContactNumber;

  FoodDonation({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.expiryDate,
    required this.location,
    required this.donorName,
    required this.donorAvatar,
    required this.imageUrl,
    required this.postedTime,
    required this.donorContactNumber,
    required this.donorUid,
    this.isUrgent = false,
    this.isBookmarked = false,
    this.status = 'available',
    this.receiverName,
    this.receiverUid,
    this.receiverTrustName,
    this.receiverEmail,
    this.receiverPhone,
    this.receiverContactPerson,
    this.receiverAddress,
  });

  String get timeAgo {
    final diff = DateTime.now().difference(postedTime);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class UserProfile {
  final String name;
  final String email;
  final String phone;
  final String role; // donor / receiver
  final String avatarInitials;
  final int donationCount;
  final int receivedCount;
  final double impactScore;
  final String location;

  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.avatarInitials,
    required this.donationCount,
    required this.receivedCount,
    required this.impactScore,
    required this.location,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? role,
    String? avatarInitials,
    int? donationCount,
    int? receivedCount,
    double? impactScore,
    String? location,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      donationCount: donationCount ?? this.donationCount,
      receivedCount: receivedCount ?? this.receivedCount,
      impactScore: impactScore ?? this.impactScore,
      location: location ?? this.location,
    );
  }
}

class ImpactStat {
  final String label;
  final String value;
  final String icon;
  const ImpactStat(
      {required this.label, required this.value, required this.icon});
}

class NotificationModel {
  final String id;
  final String icon;
  final int colorValue;
  final String title;
  final String body;
  final DateTime time;
  bool isUnread;

  NotificationModel({
    required this.id,
    required this.icon,
    required this.colorValue,
    required this.title,
    required this.body,
    required this.time,
    this.isUnread = true,
  });

  String get timeAgo {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${(diff.inDays / 7).floor()} weeks ago';
  }
}
