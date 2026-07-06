import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../data/mock_data.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class ImpactScreen extends StatefulWidget {
  const ImpactScreen({super.key});

  @override
  State<ImpactScreen> createState() => _ImpactScreenState();
}

class _ImpactScreenState extends State<ImpactScreen> {
  final AuthService _auth = AuthService();
  final FirestoreService _firestore = FirestoreService();
  String? _currentUserName;
  String? _currentUserRole;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (_auth.currentUser == null) return;
    try {
      final userDoc = await _firestore.getUser(_auth.currentUser!.uid);
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _currentUserName = data['fullName'] ?? 'User';
          _currentUserRole = data['activeRole'] ?? 'donor';
        });
      }
    } catch (e) {
      print('❌ [ImpactScreen] Error loading user data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);
    final user = MockData.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
      appBar: AppBar(
        backgroundColor:
            theme.isDarkMode ? AppTheme.darkGreen : AppTheme.primaryGreen,
        title: Text(lang.t('impact'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Big impact card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: theme.isDarkMode
                      ? [AppTheme.darkGreen, const Color(0xFF1B5E20)]
                      : [AppTheme.primaryGreen, AppTheme.darkGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🌍 ${lang.t('collectiveImpact')}',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.85), fontSize: 14)),
                  const SizedBox(height: 8),
                  StreamBuilder<int>(
                    stream: _firestore.getTotalMeals(),
                    builder: (context, snapshot) {
                      final meals = snapshot.data ?? 0;
                      return Text('$meals ${lang.t('mealsShared')}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w900));
                    },
                  ),
                  const SizedBox(height: 6),
                  Text('Since Food Bridge launched in Chennai',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.7), fontSize: 13)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _MiniStat('312', lang.t('families')),
                      const SizedBox(width: 24),
                      _MiniStat('89', lang.t('donors')),
                      const SizedBox(width: 24),
                      _MiniStat('624kg', lang.t('saved')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('${lang.t('personalImpact')} 🌟',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.getTextDarkColor(theme.isDarkMode))),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                    child: _currentUserRole == 'donor' &&
                            _auth.currentUser != null
                        ? StreamBuilder<int>(
                            stream: _firestore
                                .getDonorDonationCount(_auth.currentUser!.uid),
                            builder: (context, snapshot) {
                              final count = snapshot.data ?? 0;
                              return _ImpactCard(
                                  '$count',
                                  lang.t('donationsMade'),
                                  Icons.volunteer_activism_rounded,
                                  AppTheme.primaryGreen,
                                  theme.isDarkMode);
                            })
                        : _ImpactCard(
                            '${user.donationCount}',
                            lang.t('donationsMade'),
                            Icons.volunteer_activism_rounded,
                            AppTheme.primaryGreen,
                            theme.isDarkMode)),
                const SizedBox(width: 12),
                Expanded(
                    child: _currentUserRole == 'receiver' &&
                            _auth.currentUser != null
                        ? StreamBuilder<int>(
                            stream: _firestore.getReceiverAcceptedCount(
                                _auth.currentUser!.uid),
                            builder: (context, snapshot) {
                              final count = snapshot.data ?? 0;
                              return _ImpactCard(
                                  '$count',
                                  lang.t('foodReceived'),
                                  Icons.restaurant_menu_rounded,
                                  AppTheme.accentOrange,
                                  theme.isDarkMode);
                            })
                        : _ImpactCard(
                            '${user.receivedCount}',
                            lang.t('foodReceived'),
                            Icons.restaurant_menu_rounded,
                            AppTheme.accentOrange,
                            theme.isDarkMode)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _ImpactCard('48', lang.t('peopleHelped'),
                        Icons.people_rounded, Colors.blue, theme.isDarkMode)),
                const SizedBox(width: 12),
                Expanded(
                    child: _ImpactCard(
                        '${user.impactScore} ⭐',
                        lang.t('rating'),
                        Icons.star_rounded,
                        Colors.amber,
                        theme.isDarkMode)),
              ],
            ),
            const SizedBox(height: 24),

            Text('${lang.t('monthlyActivity')} 📊',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.getTextDarkColor(theme.isDarkMode))),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.getCardColor(theme.isDarkMode),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 10),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.t('weeklyDonations'),
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppTheme.getTextGreyColor(theme.isDarkMode))),
                  const SizedBox(height: 16),
                  _SimpleBarChart(isDarkMode: theme.isDarkMode),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('${lang.t('foodCategories')} 🥘',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.getTextDarkColor(theme.isDarkMode))),
            const SizedBox(height: 14),
            ...[
              _CategoryBar(lang.t('cookedFood'), 0.45, AppTheme.primaryGreen,
                  theme.isDarkMode),
              _CategoryBar(
                  lang.t('bakery'), 0.25, Colors.orange, theme.isDarkMode),
              _CategoryBar(
                  lang.t('fruitsVeg'), 0.18, Colors.blue, theme.isDarkMode),
              _CategoryBar(
                  lang.t('others'), 0.12, Colors.purple, theme.isDarkMode),
            ],
            const SizedBox(height: 24),

            // Leaderboard
            Text('${lang.t('topDonors')} 🏆',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.getTextDarkColor(theme.isDarkMode))),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.getCardColor(theme.isDarkMode),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 10),
                ],
              ),
              child: Column(
                children: [
                  _LeaderboardItem(
                      '🥇',
                      'Hotel Saravana',
                      '48 ${lang.t('meals')}',
                      AppTheme.primaryGreen,
                      theme.isDarkMode),
                  Divider(
                      height: 1,
                      color: AppTheme.getDividerColor(theme.isDarkMode)),
                  _LeaderboardItem('🥈', 'Raja Bakery', '36 ${lang.t('meals')}',
                      Colors.grey, theme.isDarkMode),
                  Divider(
                      height: 1,
                      color: AppTheme.getDividerColor(theme.isDarkMode)),
                  _LeaderboardItem('🥉', 'Priya S.', '24 ${lang.t('meals')}',
                      Colors.brown, theme.isDarkMode),
                  Divider(
                      height: 1,
                      color: AppTheme.getDividerColor(theme.isDarkMode)),
                  _LeaderboardItem(
                      '4️⃣',
                      'Lakshmi Tiffins',
                      '18 ${lang.t('meals')}',
                      AppTheme.getTextGreyColor(theme.isDarkMode),
                      theme.isDarkMode),
                  Divider(
                      height: 1,
                      color: AppTheme.getDividerColor(theme.isDarkMode)),
                  _LeaderboardItem(
                      '5️⃣',
                      'You',
                      '${_currentUserRole == "donor" && _currentUserName != null ? 0 : user.donationCount} ${lang.t('meals')}',
                      AppTheme.primaryGreen,
                      theme.isDarkMode),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String value;
  final String label;
  const _MiniStat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22)),
        Text(label,
            style:
                TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12)),
      ],
    );
  }
}

class _ImpactCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final bool isDarkMode;
  const _ImpactCard(
      this.value, this.label, this.icon, this.color, this.isDarkMode);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(isDarkMode),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w900, fontSize: 24, color: color)),
          Text(label,
              style: TextStyle(
                  color: AppTheme.getTextGreyColor(isDarkMode), fontSize: 12)),
        ],
      ),
    );
  }
}

class _SimpleBarChart extends StatelessWidget {
  final bool isDarkMode;
  const _SimpleBarChart({required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    final data = [
      ('Mon', 2.0),
      ('Tue', 5.0),
      ('Wed', 3.0),
      ('Thu', 7.0),
      ('Fri', 4.0),
      ('Sat', 8.0),
      ('Sun', 6.0),
    ];
    const maxVal = 8.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: data.map((item) {
        final heightRatio = item.$2 / maxVal;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              children: [
                Text('${item.$2.toInt()}',
                    style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.getTextGreyColor(isDarkMode))),
                const SizedBox(height: 4),
                Container(
                  height: 80 * heightRatio,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen
                        .withOpacity(0.3 + 0.7 * heightRatio),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(item.$1,
                    style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.getTextGreyColor(isDarkMode))),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final String label;
  final double fraction;
  final Color color;
  final bool isDarkMode;
  const _CategoryBar(this.label, this.fraction, this.color, this.isDarkMode);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: AppTheme.getTextDarkColor(isDarkMode))),
              const Spacer(),
              Text('${(fraction * 100).toInt()}%',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: fraction,
              backgroundColor: color.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardItem extends StatelessWidget {
  final String rank;
  final String name;
  final String count;
  final Color color;
  final bool isDarkMode;
  const _LeaderboardItem(
      this.rank, this.name, this.count, this.color, this.isDarkMode);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(rank, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withOpacity(0.2),
            child: Text(name[0],
                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(name,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.getTextDarkColor(isDarkMode))),
          ),
          Text(count,
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
