import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  User? get currentUser => client.auth.currentUser;

  // ─── Auth ────────────────────────────────────────────────
  Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response = await client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return response;
    } catch (_) {
      return null;
    }
  }

  // ─── Products ────────────────────────────────────────────
  Future<List<Product>> getProducts({String? search, String? category}) async {
    try {
      var query = client.from('products').select();
      if (search != null && search.isNotEmpty) {
        query = query.ilike('name', '%$search%');
      }
      if (category != null && category.isNotEmpty) {
        query = query.eq('category', category);
      }
      final data = await query.order('name');
      return (data as List).map((e) => Product.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  // ─── Customers ───────────────────────────────────────────
  Future<List<Customer>> getCustomers({String? search}) async {
    try {
      var query = client.from('customers').select();
      if (search != null && search.isNotEmpty) {
        query = query.or('name.ilike.%$search%,phone.ilike.%$search%');
      }
      final data = await query.order('name');
      return (data as List).map((e) => Customer.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Customer?> addCustomer(Map<String, dynamic> data) async {
    try {
      final response =
          await client.from('customers').insert(data).select().single();
      return Customer.fromMap(response);
    } catch (_) {
      return null;
    }
  }

  Future<bool> updateCustomer(String id, Map<String, dynamic> data) async {
    try {
      await client.from('customers').update(data).eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCustomer(String id) async {
    try {
      await client.from('customers').delete().eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── Transactions ─────────────────────────────────────────
  Future<List<Transaction>> getActiveTransactions({String? search}) async {
    try {
      var query = client
          .from('transactions')
          .select()
          .eq('status', 'pending');
      if (search != null && search.isNotEmpty) {
        query = query.or(
            'invoice_number.ilike.%$search%,customer_name.ilike.%$search%');
      }
      final data = await query.order('created_at', ascending: false);
      return (data as List).map((e) => Transaction.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Transaction>> getTransactionHistory({String? search}) async {
    try {
      var query = client
          .from('transactions')
          .select()
          .neq('status', 'pending');
      if (search != null && search.isNotEmpty) {
        query = query.or(
            'invoice_number.ilike.%$search%,customer_name.ilike.%$search%');
      }
      final data = await query.order('created_at', ascending: false);
      return (data as List).map((e) => Transaction.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<String?> createTransaction(Map<String, dynamic> data) async {
    try {
      final response =
          await client.from('transactions').insert(data).select().single();
      return response['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<bool> updateTransactionStatus(String id, String status) async {
    try {
      await client
          .from('transactions')
          .update({'status': status}).eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> addTransactionItems(List<Map<String, dynamic>> items) async {
    try {
      await client.from('transaction_items').insert(items);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── Cash Report ──────────────────────────────────────────
  Future<List<CashReport>> getCashReports({int days = 30}) async {
    try {
      final since = DateTime.now().subtract(Duration(days: days));
      final data = await client
          .from('transactions')
          .select('created_at, total_amount, invoice_number, status')
          .gte('created_at', since.toIso8601String())
          .order('created_at', ascending: false);

      final Map<String, CashReport> reportMap = {};
      for (final row in (data as List)) {
        final date = DateTime.parse(row['created_at']);
        final dateKey =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final existing = reportMap[dateKey];
        final amount = (row['total_amount'] ?? 0).toDouble();
        if (existing == null) {
          reportMap[dateKey] = CashReport(
            date: DateTime(date.year, date.month, date.day),
            lastInvoice: row['invoice_number'],
            totalIncome: amount,
            transactionCount: 1,
          );
        } else {
          reportMap[dateKey] = CashReport(
            date: existing.date,
            lastInvoice: existing.lastInvoice,
            totalIncome: existing.totalIncome + amount,
            transactionCount: existing.transactionCount + 1,
          );
        }
      }
      final reports = reportMap.values.toList();
      reports.sort((a, b) => b.date.compareTo(a.date));
      return reports;
    } catch (_) {
      return [];
    }
  }

  // ─── Expenses ─────────────────────────────────────────────
  Future<List<Expense>> getExpenses({String? search, DateTime? date}) async {
    try {
      var query = client.from('expenses').select();
      if (search != null && search.isNotEmpty) {
        query = query.ilike('description', '%$search%');
      }
      if (date != null) {
        final dateStr =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        query = query.eq('date', dateStr);
      }
      final data = await query.order('date', ascending: false);
      return (data as List).map((e) => Expense.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> addExpense(Map<String, dynamic> data) async {
    try {
      await client.from('expenses').insert(data);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteExpense(String id) async {
    try {
      await client.from('expenses').delete().eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── Settings ────────────────────────────────────────────
  Future<Map<String, dynamic>?> getSettings() async {
    try {
      final userId = currentUser?.id;
      if (userId == null) return null;
      return await client
          .from('settings')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveSettings(Map<String, dynamic> data) async {
    try {
      final userId = currentUser?.id;
      if (userId == null) return false;
      await client.from('settings').upsert({
        ...data,
        'user_id': userId,
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
