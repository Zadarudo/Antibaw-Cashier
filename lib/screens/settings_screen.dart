import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_theme.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _printerController = TextEditingController();
  final _logoUrlController = TextEditingController();
  final _receiptFooterController = TextEditingController();
  bool _isLoading = false;
  bool _isSaving = false;
  bool _printReceipt = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _printerController.dispose();
    _logoUrlController.dispose();
    _receiptFooterController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final settings = await SupabaseService().getSettings();
    if (mounted && settings != null) {
      setState(() {
        _printerController.text = settings['printer_name'] ?? '';
        _logoUrlController.text = settings['logo_url'] ?? '';
        _receiptFooterController.text = settings['receipt_footer'] ?? '';
        _printReceipt = settings['print_receipt'] ?? true;
      });
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final ok = await SupabaseService().saveSettings({
      'printer_name': _printerController.text.trim(),
      'logo_url': _logoUrlController.text.trim(),
      'receipt_footer': _receiptFooterController.text.trim(),
      'print_receipt': _printReceipt,
    });
    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        showSuccessSnackbar(context, 'Pengaturan tersimpan');
      } else {
        showErrorSnackbar(context, 'Gagal menyimpan pengaturan');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(title: 'Settings'),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel('Printer'),
                  const SizedBox(height: AppTheme.spacingS),
                  _settingTile(
                    title: '1. Pilih Printer',
                    subtitle: _printerController.text.isEmpty
                        ? 'Belum dipilih'
                        : _printerController.text,
                    icon: Icons.print_outlined,
                    onTap: () => _showInputDialog(
                      title: 'Nama Printer',
                      hint: 'Masukkan nama atau IP printer',
                      controller: _printerController,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingS),
                  _settingToggle(
                    title: 'Cetak Struk Otomatis',
                    subtitle: 'Cetak struk setelah setiap transaksi',
                    icon: Icons.receipt_outlined,
                    value: _printReceipt,
                    onChanged: (v) => setState(() => _printReceipt = v),
                  ),

                  const SizedBox(height: AppTheme.spacingM),
                  _sectionLabel('Tampilan'),
                  const SizedBox(height: AppTheme.spacingS),
                  _settingTile(
                    title: '2. Pilih Logo',
                    subtitle: _logoUrlController.text.isEmpty
                        ? 'Belum dipilih'
                        : 'Logo dipilih',
                    icon: Icons.image_outlined,
                    onTap: () => _showInputDialog(
                      title: 'URL Logo',
                      hint: 'https://...',
                      controller: _logoUrlController,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingS),
                  _settingTile(
                    title: 'Footer Struk',
                    subtitle: _receiptFooterController.text.isEmpty
                        ? 'Tambahkan pesan di bawah struk'
                        : _receiptFooterController.text,
                    icon: Icons.notes_outlined,
                    onTap: () => _showInputDialog(
                      title: 'Footer Struk',
                      hint: 'Terima kasih atas kunjungan Anda!',
                      controller: _receiptFooterController,
                      multiline: true,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingM),
                  _sectionLabel('Akun'),
                  const SizedBox(height: AppTheme.spacingS),
                  _settingTile(
                    title: 'Ubah Password',
                    subtitle: 'Ganti kata sandi akun Anda',
                    icon: Icons.lock_outline,
                    onTap: _changePassword,
                  ),

                  const SizedBox(height: AppTheme.spacingXL),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                AppTheme.radiusMedium)),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Text('Simpan Pengaturan',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingM),

                  // App info
                  Center(
                    child: Text(
                      'Kasir App v1.0.0',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textHint),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingM),
                ],
              ),
            ),
    );
  }

  Widget _sectionLabel(String label) => Text(
        label,
        style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 0.8),
      );

  Widget _settingTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              ),
              child: Icon(icon, color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppTheme.textPrimary)),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppTheme.textHint, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _settingToggle({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingM, vertical: AppTheme.spacingS),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 20),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.textPrimary)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppTheme.primary,
          ),
        ],
      ),
    );
  }

  Future<void> _showInputDialog({
    required String title,
    required String hint,
    required TextEditingController controller,
    bool multiline = false,
  }) async {
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge)),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: multiline ? 3 : 1,
          decoration: InputDecoration(hintText: hint),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary),
            child: const Text('OK',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _changePassword() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge)),
        title: const Text('Ubah Password',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password Baru',
                  hintText: '••••••••'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              final newPassword = newCtrl.text.trim();
              Navigator.pop(context);
              if (newPassword.length < 6) {
                if (mounted) {
                  showErrorSnackbar(context, 'Password minimal 6 karakter');
                }
                return;
              }
              try {
                await SupabaseService().client.auth.updateUser(
                  UserAttributes(password: newPassword),
                );
                if (mounted) {
                  showSuccessSnackbar(context, 'Password berhasil diubah');
                }
              } catch (_) {
                if (mounted) {
                  showErrorSnackbar(context, 'Gagal mengubah password');
                }
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary),
            child: const Text('Simpan',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    currentCtrl.dispose();
    newCtrl.dispose();
  }
}
