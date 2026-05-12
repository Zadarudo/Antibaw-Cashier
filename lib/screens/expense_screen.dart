import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  List<Expense> _expenses = [];
  bool _isLoading = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? search}) async {
    setState(() => _isLoading = true);
    _expenses = await SupabaseService().getExpenses(search: search);
    if (mounted) setState(() => _isLoading = false);
  }

  double get _totalToday {
    final now = DateTime.now();
    return _expenses
        .where((e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day)
        .fold(0, (sum, e) => sum + e.amount);
  }

  double get _totalAll =>
      _expenses.fold(0, (sum, e) => sum + e.amount);

  void _openAddForm() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge)),
      ),
      builder: (_) => const _ExpenseFormSheet(),
    );
    if (result == true) _load();
  }

  void _confirmDelete(Expense expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge)),
        title: const Text('Hapus Pengeluaran',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Hapus "${expense.description}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error),
            child: const Text('Hapus',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final ok = await SupabaseService().deleteExpense(expense.id);
      if (mounted) {
        if (ok) {
          showSuccessSnackbar(context, 'Pengeluaran dihapus');
          _load();
        } else {
          showErrorSnackbar(context, 'Gagal menghapus');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(
        title: 'Pengeluaran',
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary
          if (_expenses.isNotEmpty)
            Container(
              margin: const EdgeInsets.all(AppTheme.spacingM),
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                border: Border.all(
                    color: AppTheme.error.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _summaryItem('Hari Ini',
                        formatCurrency(_totalToday)),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: AppTheme.error.withValues(alpha: 0.2),
                  ),
                  Expanded(
                    child: _summaryItem(
                        'Total', formatCurrency(_totalAll), bold: true),
                  ),
                ],
              ),
            ),

          AppSearchBar(
            hint: 'Cari pengeluaran...',
            controller: _searchController,
            onChanged: (q) => _load(search: q),
          ),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primary))
                : _expenses.isEmpty
                    ? const EmptyState(
                        message: 'Data tidak ditemukan.',
                        icon: Icons.money_off_outlined,
                      )
                    : RefreshIndicator(
                        color: AppTheme.primary,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingM),
                          itemCount: _expenses.length,
                          itemBuilder: (_, i) =>
                              _buildCard(_expenses[i]),
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionButton(
        label: 'Tambah Pengeluaran',
        onPressed: _openAddForm,
        prefix: const Icon(Icons.add, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _summaryItem(String label, String value, {bool bold = false}) =>
      Column(
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: AppTheme.error,
            ),
          ),
        ],
      );

  Widget _buildCard(Expense expense) {
    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppTheme.spacingM),
        margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _confirmDelete(expense),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingM,
              vertical: AppTheme.spacingXS),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: const Icon(Icons.trending_down,
                color: AppTheme.error, size: 22),
          ),
          title: Text(
            expense.description,
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppTheme.textPrimary),
          ),
          subtitle: Text(
            formatDate(expense.date) +
                (expense.category != null
                    ? ' • ${expense.category}'
                    : ''),
            style: const TextStyle(
                fontSize: 12, color: AppTheme.textSecondary),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCurrency(expense.amount),
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.error),
              ),
              if (expense.note != null)
                Text(expense.note!,
                    style: const TextStyle(
                        fontSize: 10, color: AppTheme.textHint)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpenseFormSheet extends StatefulWidget {
  const _ExpenseFormSheet();

  @override
  State<_ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<_ExpenseFormSheet> {
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _selectedCategory;
  bool _isSaving = false;

  final _categories = [
    'Bahan Baku', 'Operasional', 'Gaji', 'Peralatan',
    'Listrik/Air', 'Transportasi', 'Lainnya'
  ];

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final desc = _descController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;

    if (desc.isEmpty) {
      showErrorSnackbar(context, 'Keterangan wajib diisi');
      return;
    }
    if (amount <= 0) {
      showErrorSnackbar(context, 'Jumlah harus lebih dari 0');
      return;
    }

    setState(() => _isSaving = true);

    final ok = await SupabaseService().addExpense({
      'description': desc,
      'amount': amount,
      'category': _selectedCategory,
      'date': DateTime.now().toIso8601String().split('T')[0],
      'note': _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    });

    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        showSuccessSnackbar(context, 'Pengeluaran ditambahkan');
        Navigator.pop(context, true);
      } else {
        showErrorSnackbar(context, 'Gagal menyimpan');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppTheme.spacingM,
        right: AppTheme.spacingM,
        top: AppTheme.spacingM,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppTheme.spacingL,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppTheme.divider,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          const Text('Tambah Pengeluaran',
              style:
                  TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: AppTheme.spacingM),
          TextField(
            controller: _descController,
            decoration: const InputDecoration(
              labelText: 'Keterangan *',
              hintText: 'Nama pengeluaran',
              prefixIcon: Icon(Icons.description_outlined,
                  color: AppTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Jumlah *',
              hintText: '50000',
              prefixText: 'Rp ',
              prefixIcon: Icon(Icons.attach_money,
                  color: AppTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          // Category dropdown
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            hint: const Text('Kategori (opsional)',
                style: TextStyle(color: AppTheme.textHint)),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.category_outlined,
                  color: AppTheme.textSecondary, size: 20),
              border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusMedium)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingM, vertical: AppTheme.spacingM),
            ),
            items: _categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _selectedCategory = v),
          ),
          const SizedBox(height: AppTheme.spacingS),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Catatan',
              hintText: 'Catatan tambahan (opsional)',
              prefixIcon: Icon(Icons.note_outlined,
                  color: AppTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMedium)),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Simpan',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
