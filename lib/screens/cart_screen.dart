import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';

class CartScreen extends StatefulWidget {
  final List<CartItem> cartItems;
  final String cashierName;
  final Function(List<CartItem>) onCartChanged;

  const CartScreen({
    super.key,
    required this.cartItems,
    required this.cashierName,
    required this.onCartChanged,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late List<CartItem> _items;
  Customer? _selectedCustomer;
  String _paymentMethod = 'Tunai';
  final _paidController = TextEditingController();
  bool _isProcessing = false;

  final _paymentMethods = ['Tunai', 'Transfer', 'QRIS', 'Kartu Debit'];

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.cartItems);
  }

  @override
  void dispose() {
    _paidController.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0, (sum, i) => sum + i.subtotal);
  double get _paid => double.tryParse(_paidController.text) ?? 0;
  double get _change => _paid - _total;

  void _updateQty(int index, int delta) {
    setState(() {
      _items[index].quantity += delta;
      if (_items[index].quantity <= 0) _items.removeAt(index);
    });
    widget.onCartChanged(_items);
  }

  Future<void> _checkout() async {
    if (_paymentMethod == 'Tunai' && _paid < _total) {
      showErrorSnackbar(context, 'Uang bayar kurang dari total');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final invoiceNumber =
          '${DateTime.now().millisecondsSinceEpoch}'.substring(5);

      final txnId = await SupabaseService().createTransaction({
        'invoice_number': invoiceNumber,
        'customer_id': _selectedCustomer?.id,
        'customer_name': _selectedCustomer?.name,
        'total_amount': _total,
        'paid_amount': _paid > 0 ? _paid : _total,
        'status': 'lunas',
        'cashier_name': widget.cashierName,
        'payment_method': _paymentMethod,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (txnId != null) {
        final items = _items
            .map((item) => {
                  'transaction_id': txnId,
                  'product_id': item.product.id.startsWith('custom_')
                      ? null
                      : item.product.id,
                  'product_name': item.product.name,
                  'price': item.product.price,
                  'quantity': item.quantity,
                  'subtotal': item.subtotal,
                })
            .toList();

        await SupabaseService().addTransactionItems(items);

        if (mounted) {
          _showReceiptDialog(invoiceNumber);
        }
      } else {
        if (mounted) showErrorSnackbar(context, 'Transaksi gagal disimpan');
      }
    } catch (e) {
      if (mounted) showErrorSnackbar(context, 'Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showReceiptDialog(String invoiceNumber) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge)),
        title: const Column(
          children: [
            Icon(Icons.check_circle, color: AppTheme.success, size: 56),
            SizedBox(height: 8),
            Text('Transaksi Berhasil',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _receiptRow('No. Invoice', invoiceNumber),
            _receiptRow('Total', formatCurrency(_total)),
            if (_paymentMethod == 'Tunai') ...[
              _receiptRow('Dibayar', formatCurrency(_paid)),
              _receiptRow('Kembalian', formatCurrency(_change),
                  highlight: true),
            ],
            _receiptRow('Metode', _paymentMethod),
            if (_selectedCustomer != null)
              _receiptRow('Pelanggan', _selectedCustomer!.name),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pop(context, true); // return to transaction screen
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMedium)),
              ),
              child: const Text('Selesai',
                  style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: highlight ? AppTheme.success : AppTheme.textPrimary)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      isLoading: _isProcessing,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppHeader(title: 'Keranjang'),
        body: _items.isEmpty
            ? const EmptyState(
                message: 'Keranjang kosong',
                icon: Icons.shopping_cart_outlined,
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cart items
                    _sectionHeader('Item Pesanan'),
                    const SizedBox(height: AppTheme.spacingS),
                    ..._items.asMap().entries.map((e) =>
                        _buildCartItem(e.key, e.value)),

                    const SizedBox(height: AppTheme.spacingM),

                    // Customer
                    _sectionHeader('Pelanggan'),
                    const SizedBox(height: AppTheme.spacingS),
                    _buildCustomerSelector(),

                    const SizedBox(height: AppTheme.spacingM),

                    // Payment
                    _sectionHeader('Metode Pembayaran'),
                    const SizedBox(height: AppTheme.spacingS),
                    _buildPaymentMethods(),

                    if (_paymentMethod == 'Tunai') ...[
                      const SizedBox(height: AppTheme.spacingM),
                      _sectionHeader('Uang Bayar'),
                      const SizedBox(height: AppTheme.spacingS),
                      TextField(
                        controller: _paidController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: '0',
                          prefixText: 'Rp ',
                          prefixIcon: Icon(Icons.attach_money,
                              color: AppTheme.textSecondary, size: 20),
                        ),
                      ),
                      if (_paid > 0 && _paid >= _total) ...[
                        const SizedBox(height: AppTheme.spacingS),
                        Container(
                          padding: const EdgeInsets.all(AppTheme.spacingM),
                          decoration: BoxDecoration(
                            color: AppTheme.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                                AppTheme.radiusMedium),
                          ),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Kembalian',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(
                                formatCurrency(_change),
                                style: const TextStyle(
                                    color: AppTheme.success,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: AppTheme.spacingM),

                    // Summary
                    _buildSummary(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
        bottomNavigationBar: _items.isEmpty
            ? null
            : BottomActionButton(
                label: 'BAYAR • ${formatCurrency(_total)}',
                onPressed: _checkout,
                isLoading: _isProcessing,
              ),
      ),
    );
  }

  Widget _sectionHeader(String title) => Text(
        title,
        style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary),
      );

  Widget _buildCartItem(int index, CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.textPrimary)),
                const SizedBox(height: 2),
                Text(formatCurrency(item.product.price),
                    style: const TextStyle(
                        color: AppTheme.primary, fontSize: 13)),
              ],
            ),
          ),
          Row(
            children: [
              _qtyButton(Icons.remove, () => _updateQty(index, -1)),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingS),
                child: Text(
                  '${item.quantity}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppTheme.textPrimary),
                ),
              ),
              _qtyButton(Icons.add, () => _updateQty(index, 1)),
              const SizedBox(width: AppTheme.spacingS),
              Text(formatCurrency(item.subtotal),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                      fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: Icon(icon, size: 16, color: AppTheme.primary),
        ),
      );

  Widget _buildCustomerSelector() {
    return GestureDetector(
      onTap: _selectCustomer,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_outline,
                color: AppTheme.textSecondary, size: 20),
            const SizedBox(width: AppTheme.spacingS),
            Expanded(
              child: _selectedCustomer == null
                  ? const Text('Pilih pelanggan (opsional)',
                      style: TextStyle(
                          color: AppTheme.textHint, fontSize: 14))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_selectedCustomer!.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14)),
                        if (_selectedCustomer!.phone != null)
                          Text(_selectedCustomer!.phone!,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary)),
                      ],
                    ),
            ),
            if (_selectedCustomer != null)
              GestureDetector(
                onTap: () => setState(() => _selectedCustomer = null),
                child: const Icon(Icons.close,
                    color: AppTheme.textSecondary, size: 18),
              )
            else
              const Icon(Icons.chevron_right,
                  color: AppTheme.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _selectCustomer() async {
    final result = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLarge)),
      ),
      builder: (_) => const _CustomerPickerSheet(),
    );
    if (result != null) setState(() => _selectedCustomer = result);
  }

  Widget _buildPaymentMethods() {
    return Wrap(
      spacing: AppTheme.spacingS,
      children: _paymentMethods.map((method) {
        final selected = _paymentMethod == method;
        return ChoiceChip(
          label: Text(method),
          selected: selected,
          onSelected: (_) => setState(() => _paymentMethod = method),
          selectedColor: AppTheme.primary.withValues(alpha: 0.15),
          labelStyle: TextStyle(
            color: selected ? AppTheme.primary : AppTheme.textSecondary,
            fontWeight:
                selected ? FontWeight.w700 : FontWeight.normal,
          ),
          side: BorderSide(
              color: selected ? AppTheme.primary : AppTheme.divider),
          backgroundColor: Colors.white,
        );
      }).toList(),
    );
  }

  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Jumlah item',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
              Text(
                  '${_items.fold(0, (s, i) => s + i.quantity)} item',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
          const Divider(height: AppTheme.spacingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
              Text(
                formatCurrency(_total),
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerPickerSheet extends StatefulWidget {
  const _CustomerPickerSheet();

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  List<Customer> _customers = [];
  bool _isLoading = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? search}) async {
    setState(() => _isLoading = true);
    _customers = await SupabaseService().getCustomers(search: search);
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (_, controller) => Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: AppTheme.spacingS),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
            child: Text('Pilih Pelanggan',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          AppSearchBar(
            hint: 'Cari nama atau telepon...',
            controller: _searchController,
            onChanged: (q) => _load(search: q),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primary))
                : _customers.isEmpty
                    ? const EmptyState(
                        message: 'Tidak ada pelanggan',
                        icon: Icons.person_off_outlined,
                      )
                    : ListView.builder(
                        controller: controller,
                        itemCount: _customers.length,
                        itemBuilder: (_, i) {
                          final c = _customers[i];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.primary
                                  .withValues(alpha: 0.1),
                              child: Text(
                                c.name[0].toUpperCase(),
                                style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            title: Text(c.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: c.phone != null
                                ? Text(c.phone!)
                                : null,
                            onTap: () => Navigator.pop(context, c),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
