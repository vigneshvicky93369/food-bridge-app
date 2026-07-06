import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../models/food_donation.dart';
import 'donate_food_screen.dart';
import 'receive_food_screen.dart';
import 'profile_screen.dart';
import 'impact_screen.dart';
import 'notifications_screen.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/notification_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final AuthService _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);

    return FutureBuilder<UserRole?>(
      future: _auth.getUserRole(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        UserRole? role = snapshot.data;
        List<Widget> pages;
        List<BottomNavigationBarItem> items;

        if (role == UserRole.donor) {
          pages = [
            const _HomeContent(),
            const DonateFoodScreen(),
            const ImpactScreen(),
            const ProfileScreen(),
          ];
          items = [
            BottomNavigationBarItem(
                icon: const Icon(Icons.home_rounded), label: lang.t('home')),
            BottomNavigationBarItem(
                icon: const Icon(Icons.volunteer_activism_rounded),
                label: lang.t('donate')),
            BottomNavigationBarItem(
                icon: const Icon(Icons.bar_chart_rounded),
                label: lang.t('impact')),
            BottomNavigationBarItem(
                icon: const Icon(Icons.person_rounded),
                label: lang.t('profile')),
          ];
          if (_currentIndex >= pages.length) _currentIndex = 0;
        } else {
          // receiver
          pages = [
            const _HomeContent(),
            const ReceiveFoodScreen(),
            const ImpactScreen(),
            const ProfileScreen(),
          ];
          items = [
            BottomNavigationBarItem(
                icon: const Icon(Icons.home_rounded), label: lang.t('home')),
            BottomNavigationBarItem(
                icon: const Icon(Icons.restaurant_menu_rounded),
                label: lang.t('findFood')),
            BottomNavigationBarItem(
                icon: const Icon(Icons.bar_chart_rounded),
                label: lang.t('impact')),
            BottomNavigationBarItem(
                icon: const Icon(Icons.person_rounded),
                label: lang.t('profile')),
          ];
          if (_currentIndex >= pages.length) _currentIndex = 0;
        }

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: AppTheme.getCardColor(theme.isDarkMode),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (i) => setState(() => _currentIndex = i),
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppTheme.primaryGreen,
              unselectedItemColor: AppTheme.getTextGreyColor(theme.isDarkMode),
              backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
              elevation: 0,
              selectedFontSize: 11,
              unselectedFontSize: 11,
              items: items,
            ),
          ),
        );
      },
    );
  }
}

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  String _selectedCategory = 'All';
  final AuthService _auth = AuthService();

  void _showWasteDialog(
      BuildContext context, LanguageProvider lang, ThemeProvider theme) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: Text('${lang.t('reduceWaste')} 🌱',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.getTextDarkColor(theme.isDarkMode))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Did you know?',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: AppTheme.primaryGreen)),
            const SizedBox(height: 8),
            Text(
                'Nearly 1/3 of all food produced globally is wasted. By sharing your surplus, you help reduce methane emissions and save our planet!',
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(theme.isDarkMode))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('close'),
                style: const TextStyle(
                    color: AppTheme.primaryGreen, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final firestoreService = Provider.of<FirestoreService>(context);

    return FutureBuilder<UserRole?>(
      future: _auth.getUserRole(),
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final UserRole? role = roleSnapshot.data;

        return StreamBuilder<List<FoodDonation>>(
          stream: role == UserRole.donor
              ? firestoreService.getDonorDonations(_auth.currentUser!.uid)
              : firestoreService.getReceiverDonations(_auth.currentUser!.uid),
          builder: (context, donationSnapshot) {
            if (donationSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            final List<FoodDonation> donations = donationSnapshot.data ?? [];

            List<FoodDonation> getFiltered() {
              var filtered = donations;

              if (_selectedCategory == 'All') return filtered;
              if (_selectedCategory == 'Urgent') {
                return filtered.where((d) => d.isUrgent).toList();
              }
              return filtered
                  .where((d) => d.category == _selectedCategory)
                  .toList();
            }

            final filtered = getFiltered();

            return Scaffold(
              backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
              body: RefreshIndicator(
                onRefresh: () async {
                  await Future.delayed(const Duration(seconds: 1));
                },
                color: AppTheme.primaryGreen,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: theme.isDarkMode
                                ? const [AppTheme.darkGreen, Color(0xFF1B5E20)]
                                : const [
                                    AppTheme.primaryGreen,
                                    AppTheme.darkGreen
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(28),
                            bottomRight: Radius.circular(28),
                          ),
                        ),
                        padding: EdgeInsets.only(
                          top: MediaQuery.of(context).padding.top + 16,
                          left: 20,
                          right: 20,
                          bottom: 24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.handshake_rounded,
                                    color: Colors.white, size: 26),
                                const SizedBox(width: 8),
                                const Text(
                                  'FOOD BRIDGE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const Spacer(),
                                GestureDetector(
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const NotificationsScreen())),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Stack(
                                      children: [
                                        const Icon(Icons.notifications_outlined,
                                            color: Colors.white, size: 24),
                                        Positioned(
                                          top: 0,
                                          right: 0,
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: AppTheme.accentOrange,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              lang.t('helloChangemaker'),
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 14),
                            ),
                            Text(
                              lang.t('whatWouldYouLike'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _QuickChip(
                                      icon: Icons.volunteer_activism,
                                      label: lang.t('shareFood'),
                                      onTap: () {
                                        final homeState =
                                            context.findAncestorStateOfType<
                                                _HomeScreenState>();
                                        if (homeState != null) {
                                          homeState.setState(() =>
                                              homeState._currentIndex = 2);
                                        }
                                      }),
                                  const SizedBox(width: 10),
                                  _QuickChip(
                                      icon: Icons.people_outline,
                                      label: lang.t('helpCommunity'),
                                      onTap: () {
                                        final homeState =
                                            context.findAncestorStateOfType<
                                                _HomeScreenState>();
                                        if (homeState != null) {
                                          homeState.setState(() =>
                                              homeState._currentIndex = 3);
                                        }
                                      }),
                                  const SizedBox(width: 10),
                                  _QuickChip(
                                      icon: Icons.eco_outlined,
                                      label: lang.t('reduceWaste'),
                                      onTap: () => _showWasteDialog(
                                          context, lang, theme)),
                                  const SizedBox(width: 10),
                                  _QuickChip(
                                      icon: Icons.map_outlined,
                                      label: lang.t('nearMe'),
                                      onTap: () => setState(
                                          () => _selectedCategory = 'Urgent')),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: SizedBox(
                          height: 100,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: MockData.impactStats.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (_, i) {
                              final stat = MockData.impactStats[i];
                              return Container(
                                width: 120,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.getCardColor(theme.isDarkMode),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 8)
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(stat.icon,
                                        style: const TextStyle(fontSize: 20)),
                                    const SizedBox(height: 4),
                                    Text(
                                      stat.value,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    Text(
                                      stat.label,
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.getTextGreyColor(
                                              theme.isDarkMode)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ActionButton(
                                label: lang.t('donateFood'),
                                icon: Icons.volunteer_activism_rounded,
                                color: AppTheme.primaryGreen,
                                onTap: () {
                                  final homeState =
                                      context.findAncestorStateOfType<
                                          _HomeScreenState>();
                                  if (homeState != null) {
                                    homeState.setState(
                                        () => homeState._currentIndex = 2);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _ActionButton(
                                label: lang.t('receiveFood'),
                                icon: Icons.people_alt_rounded,
                                color: AppTheme.accentOrange,
                                onTap: () {
                                  final homeState =
                                      context.findAncestorStateOfType<
                                          _HomeScreenState>();
                                  if (homeState != null) {
                                    homeState.setState(
                                        () => homeState._currentIndex = 1);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                        child: Row(
                          children: [
                            Text(
                              role == UserRole.donor
                                  ? "Your Donations"
                                  : lang.t('availableNearYou'),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color:
                                    AppTheme.getTextDarkColor(theme.isDarkMode),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${filtered.length} ${lang.t('items')}',
                              style: TextStyle(
                                  color: AppTheme.getTextGreyColor(
                                      theme.isDarkMode),
                                  fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: MockData.categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final cat = MockData.categories[i];
                            final selected = _selectedCategory == cat;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedCategory = cat),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppTheme.primaryGreen
                                      : AppTheme.getCardColor(theme.isDarkMode),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? AppTheme.primaryGreen
                                        : AppTheme.getDividerColor(
                                            theme.isDarkMode),
                                  ),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.getTextGreyColor(
                                            theme.isDarkMode),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _DonationCard(donation: filtered[i]),
                          ),
                          childCount: filtered.length,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _QuickChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickChip(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonationCard extends StatefulWidget {
  final FoodDonation donation;
  const _DonationCard({required this.donation});

  @override
  State<_DonationCard> createState() => _DonationCardState();
}

class _DonationCardState extends State<_DonationCard> {
  final AuthService _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    final d = widget.donation;
    final lang = Provider.of<LanguageProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return FutureBuilder<UserRole?>(
      future: _auth.getUserRole(),
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        final UserRole? role = roleSnapshot.data;
        final isDonor = role == UserRole.donor;
        final isCurrentReceiver = d.receiverUid == _auth.currentUser?.uid;

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.getCardColor(theme.isDarkMode),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(20)),
                    child: Image.network(
                      d.imageUrl,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 160,
                        color: AppTheme.lightGreen.withOpacity(0.3),
                        child: const Icon(Icons.restaurant_rounded,
                            color: AppTheme.primaryGreen, size: 48),
                      ),
                    ),
                  ),
                  if (d.isUrgent)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.accentOrange,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          lang.t('urgent'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (isDonor &&
                      d.donorUid == _auth.currentUser?.uid &&
                      d.status == 'available')
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _showEditDialog(
                                context, d, firestoreService, lang, theme),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 8),
                                ],
                              ),
                              child: const Icon(Icons.edit,
                                  color: AppTheme.primaryGreen, size: 20),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _showDeleteDialog(
                                context, d, firestoreService, lang, theme),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 8),
                                ],
                              ),
                              child: const Icon(Icons.delete,
                                  color: Colors.red, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.4)
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            d.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color:
                                  AppTheme.getTextDarkColor(theme.isDarkMode),
                            ),
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          alignment: WrapAlignment.end,
                          children: [
                            if (d.status == 'available')
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryGreen.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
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
                                  borderRadius: BorderRadius.circular(8),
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
                                  borderRadius: BorderRadius.circular(8),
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
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryGreen.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                d.category,
                                style: const TextStyle(
                                  color: AppTheme.primaryGreen,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      d.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppTheme.getTextGreyColor(theme.isDarkMode),
                          fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.people_outline,
                            size: 15, color: AppTheme.primaryGreen),
                        const SizedBox(width: 4),
                        Text('${d.quantity} ${d.unit}',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppTheme.getTextDarkColor(
                                    theme.isDarkMode))),
                        const SizedBox(width: 16),
                        const Icon(Icons.access_time_outlined,
                            size: 15, color: AppTheme.accentOrange),
                        const SizedBox(width: 4),
                        Text('${lang.t('expires')} ${d.expiryDate}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppTheme.accentOrange)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _openMap(d.location),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 15, color: AppTheme.primaryGreen),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(d.location,
                                  style: const TextStyle(
                                      color: AppTheme.primaryGreen,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                      fontSize: 13)),
                            ),
                            Text(d.timeAgo,
                                style: TextStyle(
                                    color: AppTheme.getTextGreyColor(
                                        theme.isDarkMode),
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!isDonor || (isDonor && d.status == 'accepted'))
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined,
                              size: 15, color: AppTheme.primaryGreen),
                          const SizedBox(width: 4),
                          Text(
                              'Contact: ${d.donorContactNumber != 'N/A' ? d.donorContactNumber : 'Not available'}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: AppTheme.getTextDarkColor(
                                      theme.isDarkMode))),
                        ],
                      ),
                    // Show receiver details if donor and accepted
                    if (isDonor &&
                        d.status == 'accepted' &&
                        d.receiverTrustName != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppTheme.primaryGreen.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Receiver Details',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '🏢 ${d.receiverTrustName}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color:
                                    AppTheme.getTextDarkColor(theme.isDarkMode),
                              ),
                            ),
                            if (d.receiverContactPerson != null)
                              Text(
                                '👤 ${d.receiverContactPerson}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.getTextGreyColor(
                                      theme.isDarkMode),
                                ),
                              ),
                            if (d.receiverPhone != null)
                              Text(
                                '📞 ${d.receiverPhone}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.getTextGreyColor(
                                      theme.isDarkMode),
                                ),
                              ),
                            if (d.receiverEmail != null)
                              Text(
                                '📧 ${d.receiverEmail}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.getTextGreyColor(
                                      theme.isDarkMode),
                                ),
                              ),
                            if (d.receiverAddress != null)
                              Text(
                                '📍 ${d.receiverAddress}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.getTextGreyColor(
                                      theme.isDarkMode),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            CircleAvatar(
                              backgroundColor: AppTheme.primaryGreen,
                              radius: 16,
                              child: Text(
                                d.donorAvatar,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.donorName,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: AppTheme.getTextDarkColor(
                                            theme.isDarkMode))),
                                if (d.status == 'accepted' &&
                                    d.receiverName != null &&
                                    !isDonor)
                                  Text('Accepted by: ${d.receiverName}',
                                      style: TextStyle(
                                          color: AppTheme.getTextGreyColor(
                                              theme.isDarkMode),
                                          fontSize: 11)),
                              ],
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: SizedBox(
                            height: 38,
                            child: _buildActionButton(d, context, lang, theme,
                                firestoreService, isDonor, isCurrentReceiver),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openMap(String location) async {
    final query = Uri.encodeComponent(location);
    final url =
        Uri.parse("https://www.google.com/maps/search/?api=1&query=$query");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildActionButton(
      FoodDonation d,
      BuildContext context,
      LanguageProvider lang,
      ThemeProvider theme,
      FirestoreService firestoreService,
      bool isDonor,
      bool isCurrentReceiver) {
    if (d.status == 'accepted' && isDonor) {
      return ElevatedButton(
        onPressed: () =>
            _showCollectedDialog(context, d, firestoreService, lang, theme),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          backgroundColor: Colors.amber,
          foregroundColor: Colors.black,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Text('Collect',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.black)),
      );
    } else if (d.status == 'available' && !isDonor) {
      return ElevatedButton(
        onPressed: () =>
            _showAcceptDialog(context, d, firestoreService, lang, theme),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(lang.t('accept') ?? 'Accept',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      );
    } else if (d.status == 'accepted' && isCurrentReceiver) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () => _openMap(d.location),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: AppTheme.primaryGreen,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.directions, size: 16),
                SizedBox(width: 4),
                Text('Directions',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () =>
                _showUnacceptDialog(context, d, firestoreService, lang, theme),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Unaccept',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black)),
          ),
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  void _showAcceptDialog(
      BuildContext context,
      FoodDonation d,
      FirestoreService firestoreService,
      LanguageProvider lang,
      ThemeProvider theme) async {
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

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: const Text('Accept Food 🍱',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text(
            'You are about to accept "${d.title}" from ${d.donorName}.\n\nDo you want to proceed?',
            style:
                TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await firestoreService.acceptDonation(
                d.id,
                auth.currentUser!.uid,
                receiverData,
              );

              // Open Google Maps after accepting
              final query = Uri.encodeComponent(d.location);
              final url = Uri.parse(
                  "https://www.google.com/maps/search/?api=1&query=$query");
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(lang.t('foodClaimed') ==
                          '✅ Food claimed! Donor will contact you shortly.'
                      ? '✅ Food accepted! Donor will contact you shortly.'
                      : '✅ உணவு ஏற்றுக்கொள்ளப்பட்டது! நன்கொடையாளர் உங்களை விரைவில் தொடர்பு கொள்வார்.'),
                  backgroundColor: AppTheme.primaryGreen,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 3),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(lang.t('yes') ?? 'Yes',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showUnacceptDialog(
      BuildContext context,
      FoodDonation d,
      FirestoreService firestoreService,
      LanguageProvider lang,
      ThemeProvider theme) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: const Text('Cancel Acceptance',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text(
            'Are you sure you want to cancel your acceptance of "${d.title}"?',
            style:
                TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await firestoreService.unacceptDonation(d.id);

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

  void _showEditDialog(
      BuildContext context,
      FoodDonation d,
      FirestoreService firestoreService,
      LanguageProvider lang,
      ThemeProvider theme) {
    final titleController = TextEditingController(text: d.title);
    final descController = TextEditingController(text: d.description);
    final qtyController = TextEditingController(text: d.quantity.toString());
    final locationController = TextEditingController(text: d.location);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: const Text('Edit Donation',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              TextField(
                controller: qtyController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: locationController,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final updatedDonation = FoodDonation(
                id: d.id,
                title: titleController.text,
                description: descController.text,
                category: d.category,
                quantity: int.tryParse(qtyController.text) ?? d.quantity,
                unit: d.unit,
                expiryDate: d.expiryDate,
                location: locationController.text,
                donorName: d.donorName,
                donorAvatar: d.donorAvatar,
                imageUrl: d.imageUrl,
                postedTime: d.postedTime,
                donorContactNumber: d.donorContactNumber,
                donorUid: d.donorUid,
                isUrgent: d.isUrgent,
                isBookmarked: d.isBookmarked,
                status: d.status,
              );
              await firestoreService.updateDonation(updatedDonation);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Donation updated!'),
                  backgroundColor: AppTheme.primaryGreen,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Save',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
      BuildContext context,
      FoodDonation d,
      FirestoreService firestoreService,
      LanguageProvider lang,
      ThemeProvider theme) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: const Text('Delete Donation',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text('Are you sure you want to delete "${d.title}"?',
            style:
                TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await firestoreService.deleteDonation(d.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Donation deleted!'),
                  backgroundColor: AppTheme.primaryGreen,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Delete',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showCollectedDialog(
      BuildContext context,
      FoodDonation d,
      FirestoreService firestoreService,
      LanguageProvider lang,
      ThemeProvider theme) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: const Text('Mark as Collected 🎉',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
        content: Text('Confirm that "${d.title}" has been collected?',
            style:
                TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel'),
                style: TextStyle(
                    color: AppTheme.getTextGreyColor(theme.isDarkMode))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await firestoreService.collectDonation(d.id);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      const Text('🎉 Food marked as collected! Great job!'),
                  backgroundColor: AppTheme.primaryGreen,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 3),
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
}
