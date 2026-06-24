import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database/sqflite_app_database.dart';

// Legacy singleton; new code should use the injected AppDatabase instead.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  final SqfliteAppDatabase _appDatabase = SqfliteAppDatabase();

  Future<Database> get database => _appDatabase.rawConnection;
}
