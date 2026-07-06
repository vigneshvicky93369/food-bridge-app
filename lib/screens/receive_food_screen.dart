import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../models/food_donation.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/notification_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class ReceiveFoodScreen extends StatefulWidget {
  const ReceiveFoodScreen({super.key});

  @override
  State<ReceiveFoodScreen> createState() => _ReceiveFoodScreenState();
}

class _ReceiveFoodScreenState extends State<ReceiveFoodScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  bool _urgentOnly = false;
  final AuthService _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final firestore = Provider.of<FirestoreService>(context);
    final mockData = Provider.of<MockData>(context);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
      appBar: AppBar(
        backgroundColor: AppTheme.accentOrange,
        title: Text('Find Food Near You',
            style: TextStyle(fontWeight: FontWeight.w800)),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
                _urgentOnly ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: Colors.white),
            onPressed: () => setState(() => _urgentOnly = !_urgentOnly),
            tooltip: 'Urgent Only',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppTheme.accentOrange,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: '🔍 Search food or location...',
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search, color: AppTheme.textGrey),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppTheme.textGrey),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          Container(
            color: AppTheme.getCardColor(theme.isDarkMode),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: MockData.categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final cat = MockData.categories[i];
                  final selected = _selectedCategory == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.accentOrange
                            : AppTheme.getBackgroundColor(theme.isDarkMode),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected
                              ? AppTheme.accentOrange
                              : AppTheme.getDividerColor(theme.isDarkMode),
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppTheme.getTextGreyColor(theme.isDarkMode),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<FoodDonation>>(
              stream: _auth.currentUser != null
                  ? firestore.getReceiverDonations(_auth.currentUser!.uid)
                  : firestore.getAvailableDonations(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  print('❌ Firestore error: ${snapshot.error}');
                  return Center(
                    child: Text('Error loading donations: ${snapshot.error}'),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('😔', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 12),
                        Text('No food available right now',
                            style: TextStyle(
                                color:
                                    AppTheme.getTextGreyColor(theme.isDarkMode),
                                fontSize: 16)),
                        Text('Check back soon!',
                            style: TextStyle(
                                color:
                                    AppTheme.getTextGreyColor(theme.isDarkMode),
                                fontSize: 13)),
                      ],
                    ),
                  );
                }
                // Filter results
                List<FoodDonation> getResults() {
                  final currentUserName = MockData.currentUser.name;
                  return snapshot.data!.where((d) {
                    final matchQuery = _query.isEmpty ||
                        d.title.toLowerCase().contains(_query.toLowerCase()) ||
                        d.location.toLowerCase().contains(_query.toLowerCase());
                    final matchCat = _selectedCategory == 'All' ||
                        d.category == _selectedCategory;
                    final matchUrgent = !_urgentOnly || d.isUrgent;
                    return matchQuery && matchCat && matchUrgent;
                  }).toList();
                }

                final results = getResults();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: [
                          Text(
                            '${results.length} items available',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.getTextDarkColor(
                                    theme.isDarkMode)),
                          ),
                          if (_urgentOnly) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.accentOrange,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text('⚡ Urgent',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final d = results[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _FoodListTile(
                                donation: d,
                                firestore: firestore,
                                mockData: mockData,
                                lang: lang,
                                theme: theme),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodListTile extends StatefulWidget {
  final FoodDonation donation;
  final FirestoreService firestore;
  final MockData mockData;
  final LanguageProvider lang;
  final ThemeProvider theme;

  const _FoodListTile({
    required this.donation,
    required this.firestore,
    required this.mockData,
    required this.lang,
    required this.theme,
  });

  @override
  State<_FoodListTile> createState() => _FoodListTileState();
}

class _FoodListTileState extends State<_FoodListTile> {
  final AuthService _auth = AuthService();

  Future<void> _openMap(String location) async {
    final query = Uri.encodeComponent(location);
    final url =
        Uri.parse("https://www.google.com/maps/search/?api=1&query=$query");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _showAcceptDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(widget.theme.isDarkMode),
        title: const Text('Accept Food 🍱',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text(
            'You are about to accept "${widget.donation.title}" from ${widget.donation.donorName}.\n\nDo you want to proceed?',
            style: TextStyle(
                color: AppTheme.getTextGreyColor(widget.theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(widget.theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // Get current user and receiver profile
              final auth = AuthService();
              final firestore = FirebaseFirestore.instance;
              Map<String, dynamic> receiverData = {};
              try {
                final receiverDoc = await firestore
                    .collection('receiverProfiles')
                    .doc(auth.currentUser!.uid)
                    .get();
                if (receiverDoc.exists) {
                  receiverData = receiverDoc.data() as Map<String, dynamic>;
                }
              } catch (e) {
                debugPrint('Error getting receiver data: $e');
              }

              // Update Firestore first
              await widget.firestore.acceptDonation(
                widget.donation.id,
                auth.currentUser!.uid,
                receiverData,
              );
              // Then update mock data for local state
              widget.mockData
                  .acceptFood(widget.donation.id, MockData.currentUser.name);

              final notification = NotificationModel(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                icon: '✅',
                colorValue: AppTheme.primaryGreen.value,
                title: 'Your food has been accepted!',
                body:
                    '${MockData.currentUser.name} accepted "${widget.donation.title}". They will contact you soon!',
                time: DateTime.now(),
                isUnread: true,
              );
              widget.mockData.addNotification(notification);
              NotificationService().showNotification(
                title: notification.title,
                body: notification.body,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(widget.lang.t('foodClaimed') ==
                          '✅ Food claimed! Donor will contact you shortly.'
                      ? '✅ Food accepted! Donor will contact you shortly.'
                      : '✅ உணவு ஏற்றுக்கொள்ளப்பட்டது! நன்கொடையாளர் உங்களை விரைவில் தொடர்பு கொள்வார்.'),
                  backgroundColor: AppTheme.primaryGreen,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  action: SnackBarAction(
                    label: widget.lang.t('getDirections'),
                    textColor: Colors.white,
                    onPressed: () => _openMap(widget.donation.location),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(widget.lang.t('yes') ?? 'Yes',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showCollectedDialog(BuildContext context, FoodDonation d) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(widget.theme.isDarkMode),
        title: const Text('Mark as Collected 🎉',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text(
            'Confirm that "${d.title}" has been collected by ${d.receiverName}?',
            style: TextStyle(
                color: AppTheme.getTextGreyColor(widget.theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(widget.theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // Update Firestore first
              await widget.firestore.collectDonation(d.id);
              // Then update mock data
              widget.mockData.markAsCollected(d.id);

              final notification = NotificationModel(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                icon: '🎉',
                colorValue: Colors.amber.value,
                title: 'Food Collected!',
                body:
                    '${d.donorName} marked "${d.title}" as collected. Thank you for helping reduce food waste!',
                time: DateTime.now(),
                isUnread: true,
              );
              widget.mockData.addNotification(notification);
              NotificationService().showNotification(
                title: notification.title,
                body: notification.body,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🎉 Food marked as collected! Great job!'),
                  backgroundColor: AppTheme.primaryGreen,
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 3),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Confirm',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.donation;
    final isDonor = d.donorUid == _auth.currentUser?.uid;
    final isCurrentReceiver = d.receiverUid == _auth.currentUser?.uid;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(widget.theme.isDarkMode),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: Image.network(
                d.imageUrl,
                width: 90,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 90,
                  color: AppTheme.lightGreen.withOpacity(0.3),
                  child: const Icon(Icons.restaurant_rounded,
                      color: AppTheme.primaryGreen),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Flexible(
                          child: Text(d.title,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: AppTheme.getTextDarkColor(
                                      widget.theme.isDarkMode))),
                        ),
                        if (isDonor)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryGreen.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Your Donation',
                              style: TextStyle(
                                color: AppTheme.primaryGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (d.isUrgent)
                          const Text('⚡', style: TextStyle(fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${d.quantity} ${d.unit} • ${d.category}',
                        style: TextStyle(
                            color: AppTheme.getTextGreyColor(
                                widget.theme.isDarkMode),
                            fontSize: 12)),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => _openMap(d.location),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 2,
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 13, color: AppTheme.primaryGreen),
                            Flexible(
                              child: Text(d.location,
                                  style: const TextStyle(
                                      color: AppTheme.primaryGreen,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                      fontSize: 12),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (d.status == 'accepted' && d.receiverName != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text('Accepted by: ${d.receiverName}',
                            style: TextStyle(
                                color: AppTheme.getTextGreyColor(
                                    widget.theme.isDarkMode),
                                fontSize: 11)),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Show status indicator
                        if (d.status == 'available')
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryGreen.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Available',
                              style: TextStyle(
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (d.status == 'accepted')
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Accepted',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (d.status == 'collected')
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Collected',
                              style: TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: d.isUrgent
                                ? AppTheme.accentOrange.withOpacity(0.1)
                                : AppTheme.primaryGreen.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            d.expiryDate,
                            style: TextStyle(
                              color: d.isUrgent
                                  ? AppTheme.accentOrange
                                  : AppTheme.primaryGreen,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        _buildActionButton(
                            d, context, isDonor, isCurrentReceiver),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(FoodDonation d, BuildContext context, bool isDonor,
      bool isCurrentReceiver) {
    if (d.status == 'accepted' && isDonor) {
      return ElevatedButton(
        onPressed: () => _showCollectedDialog(context, d),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.amber,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Text('Collect',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black)),
      );
    } else if (d.status == 'available' && !isDonor) {
      return ElevatedButton(
        onPressed: () => _showAcceptDialog(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accentOrange,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(widget.lang.t('accept') ?? 'Accept',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      );
    } else if (d.status == 'accepted' && isCurrentReceiver) {
      // Show Get Directions and Unaccept buttons
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton.icon(
            onPressed: () {
              // Open Google Maps
              final url =
                  'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(d.location)}';
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.directions, size: 16),
            label: const Text('Get Directions',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _showUnacceptDialog(context, d),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Unaccept',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.black)),
          ),
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  void _showUnacceptDialog(BuildContext context, FoodDonation d) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(widget.theme.isDarkMode),
        title: const Text('Cancel Acceptance',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text(
            'Are you sure you want to cancel your acceptance of "${d.title}"?',
            style: TextStyle(
                color: AppTheme.getTextGreyColor(widget.theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(widget.theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.firestore.unacceptDonation(d.id);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Acceptance cancelled'),
                  backgroundColor: AppTheme.primaryGreen,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Confirm',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
