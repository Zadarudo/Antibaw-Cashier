// models/product.dart
class Product {
  final String id;
  final String name;
  final double price;
  final String? imageUrl;
  final String? unit;
  final String? category;
  final int? stock;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.imageUrl,
    this.unit,
    this.category,
    this.stock,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id']?.toString() ?? '',
      name: map['name'] ?? map['nama'] ?? '',
      price: (map['price'] ?? map['harga'] ?? 0).toDouble(),
      imageUrl: map['image_url'] ?? map['foto'],
      unit: map['unit'] ?? map['satuan'],
      category: map['category'] ?? map['kategori'],
      stock: map['stock'] ?? map['stok'],
    );
  }
}

// models/cart_item.dart
class CartItem {
  final Product product;
  int quantity;
  String? note;

  CartItem({
    required this.product,
    this.quantity = 1,
    this.note,
  });

  double get subtotal => product.price * quantity;
}

// models/customer.dart
class Customer {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final String? email;

  Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.email,
  });

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id']?.toString() ?? '',
      name: map['name'] ?? map['nama'] ?? '',
      phone: map['phone'] ?? map['telepon'] ?? map['no_hp'],
      address: map['address'] ?? map['alamat'],
      email: map['email'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'email': email,
    };
  }
}

// models/transaction.dart
class Transaction {
  final String id;
  final String invoiceNumber;
  final String? customerId;
  final String? customerName;
  final double totalAmount;
  final double? paidAmount;
  final String status;
  final DateTime createdAt;
  final List<TransactionItem>? items;
  final String? cashierName;
  final String? branchName;
  final String? paymentMethod;

  Transaction({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    this.customerName,
    required this.totalAmount,
    this.paidAmount,
    required this.status,
    required this.createdAt,
    this.items,
    this.cashierName,
    this.branchName,
    this.paymentMethod,
  });

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id']?.toString() ?? '',
      invoiceNumber: map['invoice_number'] ?? map['no_transaksi'] ?? '',
      customerId: map['customer_id']?.toString(),
      customerName: map['customer_name'] ?? map['nama_pelanggan'],
      totalAmount: (map['total_amount'] ?? map['total'] ?? 0).toDouble(),
      paidAmount: map['paid_amount'] != null
          ? (map['paid_amount']).toDouble()
          : null,
      status: map['status'] ?? 'pending',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      cashierName: map['cashier_name'] ?? map['nama_kasir'],
      branchName: map['branch_name'] ?? map['nama_cabang'],
      paymentMethod: map['payment_method'] ?? map['metode_pembayaran'],
    );
  }

  bool get isPaid => status.toLowerCase() == 'lunas' || status.toLowerCase() == 'paid';
  bool get isPending => status.toLowerCase() == 'pending' || status.toLowerCase() == 'belum bayar';
}

// models/transaction_item.dart
class TransactionItem {
  final String id;
  final String productId;
  final String productName;
  final double price;
  final int quantity;
  final double subtotal;

  TransactionItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id']?.toString() ?? '',
      productId: map['product_id']?.toString() ?? '',
      productName: map['product_name'] ?? map['nama_produk'] ?? '',
      price: (map['price'] ?? map['harga'] ?? 0).toDouble(),
      quantity: map['quantity'] ?? map['jumlah'] ?? 1,
      subtotal: (map['subtotal'] ?? 0).toDouble(),
    );
  }
}

// models/expense.dart
class Expense {
  final String id;
  final String description;
  final double amount;
  final String? category;
  final DateTime date;
  final String? note;

  Expense({
    required this.id,
    required this.description,
    required this.amount,
    this.category,
    required this.date,
    this.note,
  });

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id']?.toString() ?? '',
      description: map['description'] ?? map['keterangan'] ?? '',
      amount: (map['amount'] ?? map['jumlah'] ?? 0).toDouble(),
      category: map['category'] ?? map['kategori'],
      date: map['date'] != null
          ? DateTime.parse(map['date'])
          : DateTime.now(),
      note: map['note'] ?? map['catatan'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'description': description,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String().split('T')[0],
      'note': note,
    };
  }
}

// models/cash_report.dart
class CashReport {
  final DateTime date;
  final String? lastInvoice;
  final double totalIncome;
  final int transactionCount;

  CashReport({
    required this.date,
    this.lastInvoice,
    required this.totalIncome,
    this.transactionCount = 0,
  });
}
