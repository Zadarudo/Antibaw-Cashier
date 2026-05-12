import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';

class CashReportScreen extends StatefulWidget {
  const CashReportScreen({super.key});

  @override
  State<CashReportScreen> createState() => _CashReportScreenState();
}

class _CashReportScreenState extends State<CashReportScreen> {
  List<CashReport> _reports = [];
  bool _isLoading = false;
  int _selectedDays = 7;

  final List<int> _dayOptions = [7, 14, 30, 90];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    _reports = await SupabaseService().getCashReports(days: _selectedDays);
    if (mounted) setState(() => _isLoading = false);
  }

  double get _grandTotal =>
      _reports.fold(0, (sum, r) => sum + r.totalIncome);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(title: 'Laporan Kas'),
      body: Column(
        children: [
          // Summary card
          Container(
            margin: const EdgeInsets.all(AppTheme.spacingM),
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary,
                  AppTheme.primary.withValues(alpha: 0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total $_selectedDays Hari Terakhir',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13),
                    ),
                    DropdownButton<int>(
                      value: _selectedDays,
                      dropdownColor: AppTheme.primaryDark,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13),
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down,
                          color: Colors.white),
                      items: _dayOptions
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text('$d hari'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedDays = v);
                          _load();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  formatCurrency(_grandTotal),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_reports.length} hari • ${_reports.fold(0, (s, r) => s + r.transactionCount)} transaksi',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12),
                ),
              ],
            ),
          ),

          // Day filter chips
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primary))
                : _reports.isEmpty
                    ? const EmptyState(
                        message: 'Belum ada data laporan',
                        icon: Icons.account_balance_wallet_outlined,
                      )
                    : RefreshIndicator(
                        color: AppTheme.primary,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingM),
                          itemCount: _reports.length,
                          itemBuilder: (_, i) =>
                              _buildReportCard(_reports[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(CashReport report) {
    final isToday = _isToday(report.date);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
      decoration: BoxDecoration(
        color: isToday
            ? AppTheme.primary.withValues(alpha: 0.04)
            : Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: isToday
            ? Border.all(
                color: AppTheme.primary.withValues(alpha: 0.2))
            : null,
        boxShadow: AppTheme.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      formatDateFull(report.date),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: isToday
                            ? AppTheme.primary
                            : AppTheme.textPrimary,
                      ),
                    ),
                    if (isToday) ...[
                      const SizedBox(width: AppTheme.spacingS),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Hari ini',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${report.transactionCount} transaksi',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
            const Divider(height: AppTheme.spacingM, color: AppTheme.divider),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Transaksi Terakhir',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      report.lastInvoice ?? '-',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textPrimary),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Uang Masuk',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      formatCurrency(report.totalIncome),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.success),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}
