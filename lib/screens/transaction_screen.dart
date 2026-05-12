import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';
import 'cart_screen.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  List<Product> _products = [];
  List<CartItem> _cartItems = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String? _cashierName;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final user = SupabaseService().currentUser;
    if (user != null) {
      final profile = await SupabaseService().getUserProfile(user.id);
      if (mounted) {
        setState(() => _cashierName = profile?['name'] ?? 'Kasir');
      }
    }
    await _loadProducts();
    setState(() => _isLoading = false);
  }

  Future<void> _loadProducts({String? search}) async {
    final products =
        await SupabaseService().getProducts(search: search);
    if (mounted) setState(() => _products = products);
  }

  void _onSearch(String query) {
    setState(() => _searchQuery = query);
    _loadProducts(search: query);
  }

  void _addToCart(Product product) {
    setState(() {
      final existing = _cartItems.indexWhere((c) => c.product.id == product.id);
      if (existing >= 0) {
        _cartItems[existing].quantity++;
      } else {
        _cartItems.add(CartItem(product: product));
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} ditambahkan'),
        duration: const Duration(milliseconds: 800),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.success,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
      ),
    );
  }

  int get _cartCount => _cartItems.fold(0, (sum, i) => sum + i.quantity);
  double get _cartTotal => _cartItems.fold(0, (sum, i) => sum + i.subtotal);

  void _openCart() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartScreen(
          cartItems: _cartItems,
          cashierName: _cashierName ?? 'Kasir',
          onCartChanged: (items) => setState(() => _cartItems = items),
        ),
      ),
    );
    if (result == true) {
      setState(() => _cartItems = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Transaksi',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
            if (_cashierName != null)
              Text(
                'Kasir: $_cashierName',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.8)),
              ),
          ],
        ),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: _cartItems.isEmpty ? null : _openCart,
                icon: const Icon(Icons.shopping_cart, color: Colors.white),
              ),
              if (_cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Custom Request'),
            Tab(text: 'Produk'),
          ],
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCustomRequestTab(),
          _buildProductsTab(),
        ],
      ),
      bottomNavigationBar: _cartItems.isNotEmpty
          ? _buildCartSummaryBar()
          : null,
    );
  }

  Widget _buildProductsTab() {
    return Column(
      children: [
        AppSearchBar(
          hint: 'Cari produk...',
          controller: _searchController,
          onChanged: _onSearch,
        ),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary))
              : _products.isEmpty
                  ? const EmptyState(
                      message: 'Belum ada produk',
                      icon: Icons.inventory_2_outlined,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingM),
                      itemCount: _products.length,
                      itemBuilder: (_, i) =>
                          _buildProductTile(_products[i]),
                    ),
        ),
      ],
    );
  }

  Widget _buildProductTile(Product product) {
    final inCart = _cartItems
        .where((c) => c.product.id == product.id)
        .fold(0, (sum, c) => sum + c.quantity);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingM, vertical: AppTheme.spacingS),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: product.imageUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  child: Image.network(product.imageUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                          Icons.image_not_supported_outlined,
                          color: AppTheme.primary)),
                )
              : const Icon(Icons.inventory_2_outlined,
                  color: AppTheme.primary),
        ),
        title: Text(
          product.name,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppTheme.textPrimary),
        ),
        subtitle: Text(
          '${formatCurrency(product.price)}${product.unit != null ? '/${product.unit}' : ''}',
          style:
              const TextStyle(color: AppTheme.primary, fontSize: 13),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (inCart > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Text(
                  '$inCart',
                  style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12),
                ),
              ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _addToCart(product),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomRequestTab() {
    final customController = TextEditingController();
    final priceController = TextEditingController();

    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppTheme.spacingS),
          const Text(
            'Tambah item custom',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: AppTheme.spacingS),
          const Text(
            'Masukkan nama layanan/produk dan harga secara manual',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: AppTheme.spacingL),
          TextField(
            controller: customController,
            decoration: const InputDecoration(
              labelText: 'Nama produk / layanan',
              hintText: 'Contoh: Peres kaki dekil',
              prefixIcon: Icon(Icons.edit_outlined,
                  color: AppTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          TextField(
            controller: priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga',
              hintText: '60000',
              prefixIcon: Icon(Icons.attach_money,
                  color: AppTheme.textSecondary, size: 20),
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: AppTheme.spacingL),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final name = customController.text.trim();
                final price =
                    double.tryParse(priceController.text.trim()) ?? 0;
                if (name.isEmpty || price <= 0) {
                  showErrorSnackbar(
                      context, 'Nama produk dan harga wajib diisi');
                  return;
                }
                final product = Product(
                  id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  price: price,
                );
                _addToCart(product);
                customController.clear();
                priceController.clear();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
              ),
              icon: const Icon(Icons.add_shopping_cart,
                  color: Colors.white, size: 20),
              label: const Text(
                'Tambah ke Keranjang',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15),
              ),
            ),
          ),
          if (_cartItems.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spacingXL),
            const Text(
              'Keranjang',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary),
            ),
            const SizedBox(height: AppTheme.spacingS),
            ..._cartItems.map((item) => Container(
                  margin:
                      const EdgeInsets.only(bottom: AppTheme.spacingS),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingM,
                      vertical: AppTheme.spacingS),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusSmall),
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
                                    fontSize: 13)),
                            Text(
                                '${formatCurrency(item.product.price)} x ${item.quantity}',
                                style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(
                        formatCurrency(item.subtotal),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildCartSummaryBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.spacingM, AppTheme.spacingS, AppTheme.spacingM, AppTheme.spacingL),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _cartItems = []),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: AppTheme.primary),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusXL)),
              ),
              child: const Text('BATAL',
                  style: TextStyle(
                      color: AppTheme.primary, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _openCart,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusXL)),
              ),
              icon: const Icon(Icons.shopping_cart, color: Colors.white, size: 18),
              label: Text(
                'KERANJANG • ${formatCurrency(_cartTotal)}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
