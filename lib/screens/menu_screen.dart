import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_theme.dart';
import '../services/supabase_service.dart';
// import '../widgets/common_widgets.dart';
import 'transaction_data_screen.dart';
import 'customer_screen.dart';
import 'cash_report_screen.dart';
import 'expense_screen.dart';
import 'settings_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String _userName = '';
  String _branchName = '';
  final String _version = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = SupabaseService().currentUser;
    if (user != null) {
      final profile = await SupabaseService().getUserProfile(user.id);
      if (mounted && profile != null) {
        setState(() {
          _userName = profile['name'] ?? 'User';
          _branchName = profile['branch_name'] ?? profile['business_name'] ?? 'Cabang Utama';
        });
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge)),
        title: const Text('Keluar',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusSmall)),
            ),
            child: const Text('Keluar',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await SupabaseService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                    AppTheme.spacingM, AppTheme.spacingL,
                    AppTheme.spacingM, AppTheme.spacingL),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _userName.isEmpty ? 'Loading...' : _userName,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Penempatan: ${_branchName.isEmpty ? '...' : _branchName.toUpperCase()}',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.8)),
                    ),
                    const SizedBox(height: AppTheme.spacingS),
                    Text(
                      'Version: $_version',
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.55)),
                    ),
                  ],
                ),
              ),

              // Grid menu
              Padding(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                child: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingS),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppTheme.spacingM,
                      crossAxisSpacing: AppTheme.spacingM,
                      childAspectRatio: 0.9,
                      children: [
                        _MenuCard(
                          icon: Icons.receipt_long,
                          label: 'Data\nTransaksi',
                          color: AppTheme.primary,
                          onTap: () => _navigate(
                              const TransactionDataScreen()),
                        ),
                        _MenuCard(
                          icon: Icons.people,
                          label: 'Pelanggan',
                          color: const Color(0xFF1E88E5),
                          onTap: () =>
                              _navigate(const CustomerScreen()),
                        ),
                        _MenuCard(
                          icon: Icons.account_balance_wallet,
                          label: 'Laporan\nKas',
                          color: const Color(0xFF43A047),
                          onTap: () =>
                              _navigate(const CashReportScreen()),
                        ),
                        _MenuCard(
                          icon: Icons.trending_down,
                          label: 'Pengeluaran',
                          color: const Color(0xFFE53935),
                          onTap: () =>
                              _navigate(const ExpenseScreen()),
                        ),
                        _MenuCard(
                          icon: Icons.settings,
                          label: 'Pengaturan',
                          color: const Color(0xFF757575),
                          onTap: () =>
                              _navigate(const SettingsScreen()),
                        ),
                        _MenuCard(
                          icon: Icons.logout,
                          label: 'Logout',
                          color: const Color(0xFF8B1A4A),
                          onTap: _logout,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigate(Widget screen) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
