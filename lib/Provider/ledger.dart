import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart' as drift;
import '../Database/model.dart';

class CustomerBalance {
  final Customer customer;
  final double totalDue;

  CustomerBalance({required this.customer, required this.totalDue});
}

class LedgerProvider extends ChangeNotifier {
  final AppDatabase db;

  LedgerProvider(this.db);

  // Store the logged-in username for the drawer header and data scoping
  String? _currentUsername;
  String? get currentUsername => _currentUsername;

  // Set the active session user
  void setCurrentUser(String username) {
    _currentUsername = username.trim();
    notifyListeners();
  }

  // ONLY return customers belonging to the currently logged-in shop owner (A to Z isolated)
  Stream<List<Customer>> watchCustomers() {
    if (_currentUsername == null || _currentUsername!.isEmpty) {
      return Stream.value([]);
    }
    return (db.select(db.customers)
      ..where((c) => c.username.equals(_currentUsername!)))
        .watch();
  }

  Stream<List<Transaction>> watchTransactions(String customerId) {
    return (db.select(db.transactions)
      ..where((t) => t.customerId.equals(customerId))
      ..orderBy([(t) => drift.OrderingTerm.desc(t.date)]))
        .watch();
  }

  Future<double> getCustomerDue(String customerId) async {
    final txs = await (db.select(db.transactions)
      ..where((t) => t.customerId.equals(customerId)))
        .get();

    double due = 0.0;
    for (var tx in txs) {
      if (tx.isCredit) {
        due += tx.amount;
      } else {
        due -= tx.amount;
      }
    }
    return due;
  }

  Future<double> getTotalMarketDue() async {
    if (_currentUsername == null) return 0.0;

    // Fetch only transactions belonging to customers tied to this user
    final userCustomers = await (db.select(db.customers)
      ..where((c) => c.username.equals(_currentUsername!)))
        .get();

    final customerIds = userCustomers.map((c) => c.id).toList();
    if (customerIds.isEmpty) return 0.0;

    final allTxs = await (db.select(db.transactions)
      ..where((t) => t.customerId.isIn(customerIds)))
        .get();

    double total = 0.0;
    for (var tx in allTxs) {
      if (tx.isCredit) {
        total += tx.amount;
      } else {
        total -= tx.amount;
      }
    }
    return total;
  }

  Future<void> addCustomer(
      String name,
      String phone,
      String city,
      String area, {
        double initialAmount = 0.0,
        String note = '',
        String? imagePath,
      }) async {
    if (_currentUsername == null) return; // Prevent writing if unauthenticated
    final customerId = DateTime.now().millisecondsSinceEpoch.toString();

    // 1. Insert into active customers ledger stamped with current user's username
    await db.into(db.customers).insert(
      CustomersCompanion.insert(
        id: customerId,
        username: drift.Value(_currentUsername!),
        name: name,
        phone: phone,
        city: drift.Value(city),
        area: drift.Value(area),
        imagePath: drift.Value(imagePath),
      ),
    );

    // 2. Insert into permanent archive table stamped with current user's username
    await db.into(db.permanentCustomerRecords).insert(
      PermanentCustomerRecordsCompanion.insert(
        id: customerId,
        username: drift.Value(_currentUsername!),
        name: name,
        phone: drift.Value(phone),
        city: drift.Value(city),
        area: drift.Value(area),
        note: drift.Value(note.isEmpty ? 'Customer Registered' : note),
        createdAt: DateTime.now(),
      ),
    );

    if (initialAmount > 0 || note.isNotEmpty) {
      final txId = '${DateTime.now().millisecondsSinceEpoch}_init';
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          customerId: customerId,
          amount: initialAmount,
          isCredit: true,
          note: note.isEmpty ? 'Opening Balance' : note,
          date: DateTime.now(),
        ),
      );
    }

    notifyListeners();
  }

  // Stream ONLY permanent records belonging to the currently logged-in shop owner
  Stream<List<PermanentCustomerRecord>> watchPermanentRecords() {
    if (_currentUsername == null || _currentUsername!.isEmpty) {
      return Stream.value([]);
    }
    return (db.select(db.permanentCustomerRecords)
      ..where((t) => t.username.equals(_currentUsername!))
      ..orderBy([(t) => drift.OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  // Update an existing permanent record
  Future<void> updatePermanentRecord(String id, String name, String phone, String city, String area, String note) async {
    await (db.update(db.permanentCustomerRecords)..where((t) => t.id.equals(id))).write(
      PermanentCustomerRecordsCompanion(
        name: drift.Value(name),
        phone: drift.Value(phone),
        city: drift.Value(city),
        area: drift.Value(area),
        note: drift.Value(note),
      ),
    );
    notifyListeners();
  }

  Future<void> addTransaction(
      String customerId,
      double amount,
      bool isCredit,
      String note, {
        String? imagePath,
      }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: id,
        customerId: customerId,
        amount: amount,
        isCredit: isCredit,
        note: note,
        date: DateTime.now(),
        imagePath: drift.Value(imagePath),
      ),
    );
    notifyListeners();
  }

  // --- Shop Profile Methods ---

  // Fetch shop profile name for the currently logged-in user
  Future<String?> getShopProfileName() async {
    if (_currentUsername == null) return null;
    final profile = await (db.select(db.shopProfiles)
      ..where((s) => s.username.equals(_currentUsername!)))
        .getSingleOrNull();
    return profile?.shopName;
  }

  // Save shop profile name (One-time creation lock)
  Future<bool> saveShopProfile(String shopName) async {
    if (_currentUsername == null) return false;

    // Check if it already exists
    final existing = await getShopProfileName();
    if (existing != null && existing.isNotEmpty) {
      return false; // Already created, cannot change or overwrite!
    }

    await db.into(db.shopProfiles).insert(
      ShopProfilesCompanion.insert(
        username: _currentUsername!,
        shopName: shopName.trim(),
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  // Check if a username already exists in the local database
  Future<bool> checkUsernameExists(String username) async {
    final user = await (db.select(db.users)
      ..where((u) => u.username.equals(username.trim())))
        .getSingleOrNull();
    return user != null;
  }

  // Register a new user and track the session
  Future<bool> registerUser(String username, String password) async {
    try {
      final cleanUsername = username.trim();
      await db.into(db.users).insert(
        UsersCompanion.insert(
          username: cleanUsername,
          password: password,
          createdAt: DateTime.now(),
        ),
      );
      _currentUsername = cleanUsername; // Track logged-in user
      notifyListeners();
      return true;
    } catch (e) {
      return false; // Returns false if unique constraint fails
    }
  }

  // Verify login credentials and track the session
  Future<bool> loginUser(String username, String password) async {
    final cleanUsername = username.trim();
    final user = await (db.select(db.users)
      ..where((u) => u.username.equals(cleanUsername) & u.password.equals(password)))
        .getSingleOrNull();

    if (user != null) {
      _currentUsername = user.username; // Track logged-in user
      notifyListeners();
      return true;
    }
    return false;
  }

  // Handle logout
  void logout() {
    _currentUsername = null;
    notifyListeners();
  }

  /// Permanently deletes a customer from the active ledger (archive remains untouched)
  Future<void> deleteCustomer(String customerId) async {
    await (db.delete(db.transactions)..where((t) => t.customerId.equals(customerId))).go();
    await (db.delete(db.customers)..where((c) => c.id.equals(customerId))).go();
    notifyListeners();
  }
  /// Permanently deletes all archived customer records for the active shop owner
  /// Permanently deletes only the selected archived customer records for the active user
  Future<void> deletePermanentRecords(List<String> ids) async {
    if (_currentUsername == null || _currentUsername!.isEmpty || ids.isEmpty) {
      return;
    }
    await (db.delete(db.permanentCustomerRecords)
      ..where(
            (t) => t.username.equals(_currentUsername!) & t.id.isIn(ids),
      ))
        .go();
    notifyListeners();
  }
}