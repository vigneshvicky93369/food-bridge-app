import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;
  String _selectedRole = 'donor';

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: AppTheme.getTextDarkColor(theme.isDarkMode)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lang.t('createAccount'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextDarkColor(theme.isDarkMode),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lang.t('joinCommunity'),
                style: TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode), fontSize: 14),
              ),
              const SizedBox(height: 28),

              // Role selector
              Text(lang.t('iWantTo'), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppTheme.getTextDarkColor(theme.isDarkMode))),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _RoleChip(
                      label: lang.t('donateFoodChip'),
                      value: 'donor',
                      selected: _selectedRole == 'donor',
                      onTap: () => setState(() => _selectedRole = 'donor'),
                      isDarkMode: theme.isDarkMode,
                    ),
                    const SizedBox(width: 12),
                    _RoleChip(
                      label: lang.t('receiveFoodChip'),
                      value: 'receiver',
                      selected: _selectedRole == 'receiver',
                      onTap: () => setState(() => _selectedRole = 'receiver'),
                      isDarkMode: theme.isDarkMode,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              TextField(
                controller: _nameController,
                style: TextStyle(color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.person_outline, color: AppTheme.primaryGreen),
                  hintText: lang.t('fullName'),
                  hintStyle: TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode).withOpacity(0.7)),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.email_outlined, color: AppTheme.primaryGreen),
                  hintText: lang.t('emailAddress'),
                  hintStyle: TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode).withOpacity(0.7)),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: TextStyle(color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.phone_outlined, color: AppTheme.primaryGreen),
                  hintText: lang.t('phoneNumber'),
                  hintStyle: TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode).withOpacity(0.7)),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordController,
                obscureText: _obscure,
                style: TextStyle(color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.primaryGreen),
                  hintText: lang.t('password'),
                  hintStyle: TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode).withOpacity(0.7)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off : Icons.visibility,
                      color: AppTheme.getTextGreyColor(theme.isDarkMode),
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          setState(() => _isLoading = true);
                          await Future.delayed(const Duration(milliseconds: 1200));
                          if (mounted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const HomeScreen()),
                            );
                          }
                        },
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(lang.t('createAccountBtn'),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;
  final bool isDarkMode;

  const _RoleChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryGreen : AppTheme.getCardColor(isDarkMode),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primaryGreen : AppTheme.getDividerColor(isDarkMode),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.getTextDarkColor(isDarkMode),
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
