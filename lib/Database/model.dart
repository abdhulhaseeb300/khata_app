import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'model.g.dart';

class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get username => text().nullable()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get city => text().nullable()();
  TextColumn get area => text().nullable()();
  TextColumn get imagePath => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get customerId => text().references(Customers, #id, onDelete: KeyAction.cascade)();
  RealColumn get amount => real()();
  BoolColumn get isCredit => boolean()();
  TextColumn get note => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get imagePath => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class PermanentCustomerRecords extends Table {
  TextColumn get id => text()();
  TextColumn get username => text().nullable()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get area => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get username => text().unique()();
  TextColumn get password => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ShopProfiles extends Table {
  TextColumn get username => text()();
  TextColumn get shopName => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {username};
}

@DriftDatabase(tables: [Customers, Transactions, PermanentCustomerRecords, Users, ShopProfiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 7; // <-- Bumped to version 7 to support ShopProfiles

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 3) {
        await migrator.createTable(permanentCustomerRecords);
      }
      if (from < 4) {
        await migrator.createTable(users);
      }
      if (from < 5) {
        await migrator.addColumn(customers, customers.username);
      }
      if (from < 6) {
        await migrator.addColumn(permanentCustomerRecords, permanentCustomerRecords.username);
      }
      if (from < 7) {
        await migrator.createTable(shopProfiles); // <-- Safely creates shop profiles table on upgrade
      }
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'shop_dues'));
    return NativeDatabase.createInBackground(file);
  });
}