import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';

class TransactionDataScreen extends StatefulWidget {
  const TransactionDataScreen({super.key});

  @override
  State<TransactionDataScreen> createState() => _TransactionDataScreenState();
}

class _TransactionDataScreenState extends State<TransactionDataScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();

  List<Transaction> _active = [];
  List<Transaction> _history = [];
  bool _isLoadingActive = false;
  bool _isLoadingHistory = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _searchController.clear();
        _loadData();
      }
    });
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({String? search}) async {
    if (_tabController.index == 0) {
      setState(() => _isLoadingActive = true);
      _active = await SupabaseService().getActiveTransactions(search: search);
      if (mounted) setState(() => _isLoadingActive = false);
    } else {
      setState(() => _isLoadingHistory = true);
      _history = await SupabaseService().getTransactionHistory(search: search);
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(
        title: 'Data Transaksi',
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Transaksi'),
            Tab(text: 'Histori'),
          ],
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
        ),
      ),
      body: Column(
        children: [
          AppSearchBar(
            hint: 'Cari invoice atau pelanggan...',
            controller: _searchController,
            onChanged: (q) => _loadData(search: q),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildList(_active, _isLoadingActive),
                _buildList(_history, _isLoadingHistory),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Transaction> items, bool loading) {
    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primary));
    }
    if (items.isEmpty) {
      return const EmptyState(
          message: 'Data Tidak Ditemukan.',
          icon: Icons.receipt_long_outlined);
    }
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: () => _loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
        itemCount: items.length,
        itemBuilder: (_, i) => _buildTransactionCard(items[i]),
      ),
    );
  }

  Widget _buildTransactionCard(Transaction txn) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Status bar on the left
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: txn.isPaid ? AppTheme.success : AppTheme.warning,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppTheme.radiusMedium),
                  bottomLeft: Radius.circular(AppTheme.radiusMedium),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                child: Row(
                  children: [
                    // Status badge
                    StatusBadge.fromStatus(txn.status),
                    const SizedBox(width: AppTheme.spacingM),

                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            txn.invoiceNumber,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppTheme.textPrimary),
                          ),
                          if (txn.customerName != null &&
                              txn.customerName!.isNotEmpty)
                            Text(txn.customerName!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          Text(
                            formatCurrency(txn.totalAmount),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppTheme.primary),
                          ),
                        ],
                      ),
                    ),

                    // Actions
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert,
                          color: AppTheme.textSecondary),
                      onSelected: (value) =>
                          _onAction(value, txn),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'detail',
                          child: Row(children: [
                            Icon(Icons.info_outline, size: 18),
                            SizedBox(width: 8),
                            Text('Detail'),
                          ]),
                        ),
                        if (txn.isPending)
                          const PopupMenuItem(
                            value: 'pay',
                            child: Row(children: [
                              Icon(Icons.check_circle_outline,
                                  size: 18, color: AppTheme.success),
                              SizedBox(width: 8),
                              Text('Tandai Lunas'),
                            ]),
                          ),
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Row(children: [
                            Icon(Icons.cancel_outlined,
                                size: 18, color: AppTheme.error),
                            SizedBox(width: 8),
                            Text('Batalkan',
                                style: TextStyle(
                                    color: AppTheme.error)),
                          ]),
                        ),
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

  void _onAction(String action, Transaction txn) async {
    switch (action) {
      case 'detail':
        _showDetail(txn);
        break;
      case 'pay':
        final ok = await SupabaseService()
            .updateTransactionStatus(txn.id, 'lunas');
        if (mounted) {
          if (ok) {
            showSuccessSnackbar(context, 'Transaksi ditandai lunas');
            _loadData();
          } else {
            showErrorSnackbar(context, 'Gagal memperbarui status');
          }
        }
        break;
      case 'cancel':
        final ok = await SupabaseService()
            .updateTransactionStatus(txn.id, 'cancelled');
        if (mounted) {
          if (ok) {
            showSuccessSnackbar(context, 'Transaksi dibatalkan');
            _loadData();
          } else {
            showErrorSnackbar(context, 'Gagal membatalkan transaksi');
          }
        }
        break;
    }
  }

  void _showDetail(Transaction txn) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLarge)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Detail Transaksi',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                StatusBadge.fromStatus(txn.status),
              ],
            ),
            const Divider(height: AppTheme.spacingL),
            _detailRow('Invoice', txn.invoiceNumber),
            if (txn.customerName != null)
              _detailRow('Pelanggan', txn.customerName!),
            _detailRow('Total', formatCurrency(txn.totalAmount)),
            if (txn.paidAmount != null)
              _detailRow('Dibayar', formatCurrency(txn.paidAmount!)),
            if (txn.paymentMethod != null)
              _detailRow('Metode', txn.paymentMethod!),
            _detailRow('Kasir', txn.cashierName ?? '-'),
            _detailRow('Tanggal', formatDateTime(txn.createdAt)),
            const SizedBox(height: AppTheme.spacingM),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13)),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      );
}
