import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';

class CustomerScreen extends StatefulWidget {
  const CustomerScreen({super.key});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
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

  void _openForm({Customer? customer}) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge)),
      ),
      builder: (_) => _CustomerFormSheet(customer: customer),
    );
    if (result == true) _load();
  }

  void _confirmDelete(Customer customer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge)),
        title: const Text('Hapus Pelanggan',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
            'Hapus "${customer.name}" dari daftar pelanggan?'),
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
            child: const Text('Hapus',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final ok = await SupabaseService().deleteCustomer(customer.id);
      if (mounted) {
        if (ok) {
          showSuccessSnackbar(context, 'Pelanggan dihapus');
          _load();
        } else {
          showErrorSnackbar(context, 'Gagal menghapus pelanggan');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(title: 'Pelanggan'),
      body: Column(
        children: [
          AppSearchBar(
            hint: 'Cari nama atau nomor telepon...',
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
                        message: 'Belum ada pelanggan',
                        icon: Icons.people_outline,
                      )
                    : RefreshIndicator(
                        color: AppTheme.primary,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingM),
                          itemCount: _customers.length,
                          itemBuilder: (_, i) =>
                              _buildCard(_customers[i]),
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionButton(
        label: 'Tambah Pelanggan',
        onPressed: () => _openForm(),
        prefix: const Icon(Icons.add, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildCard(Customer customer) {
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
        leading: CircleAvatar(
          backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
          radius: 22,
          child: Text(
            customer.name[0].toUpperCase(),
            style: const TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16),
          ),
        ),
        title: Text(
          customer.name,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.textPrimary),
        ),
        subtitle: customer.phone != null
            ? Text(customer.phone!,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary))
            : null,
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert,
              color: AppTheme.textSecondary, size: 20),
          onSelected: (value) {
            if (value == 'edit') _openForm(customer: customer);
            if (value == 'delete') _confirmDelete(customer);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(children: [
                Icon(Icons.edit_outlined, size: 18),
                SizedBox(width: 8),
                Text('Edit'),
              ]),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(children: [
                Icon(Icons.delete_outline,
                    size: 18, color: AppTheme.error),
                SizedBox(width: 8),
                Text('Hapus',
                    style: TextStyle(color: AppTheme.error)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerFormSheet extends StatefulWidget {
  final Customer? customer;
  const _CustomerFormSheet({this.customer});

  @override
  State<_CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends State<_CustomerFormSheet> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isSaving = false;

  bool get _isEdit => widget.customer != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _nameController.text = widget.customer!.name;
      _phoneController.text = widget.customer!.phone ?? '';
      _addressController.text = widget.customer!.address ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showErrorSnackbar(context, 'Nama pelanggan wajib diisi');
      return;
    }

    setState(() => _isSaving = true);

    final data = {
      'name': name,
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
    };

    bool ok;
    if (_isEdit) {
      ok = await SupabaseService().updateCustomer(widget.customer!.id, data);
    } else {
      final result = await SupabaseService().addCustomer(data);
      ok = result != null;
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        showSuccessSnackbar(context,
            _isEdit ? 'Pelanggan diperbarui' : 'Pelanggan ditambahkan');
        Navigator.pop(context, true);
      } else {
        showErrorSnackbar(context, 'Gagal menyimpan pelanggan');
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
          Text(
            _isEdit ? 'Edit Pelanggan' : 'Tambah Pelanggan',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTheme.spacingM),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nama *',
              hintText: 'Nama pelanggan',
              prefixIcon:
                  Icon(Icons.person_outline, color: AppTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'No. Telepon',
              hintText: '08xxxxxxxxxx',
              prefixIcon:
                  Icon(Icons.phone_outlined, color: AppTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          TextField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat',
              hintText: 'Alamat pelanggan (opsional)',
              prefixIcon:
                  Icon(Icons.location_on_outlined, color: AppTheme.textSecondary, size: 20),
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
                  : Text(
                      _isEdit ? 'Simpan Perubahan' : 'Tambah',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
