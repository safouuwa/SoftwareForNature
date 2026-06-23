import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database/sqflite_app_database.dart';

/// Transitional bridge kept only while the repositories migrate off the global
/// singleton and onto an injected [AppDatabase]. New code should depend on
/// `AppDatabase` (see `data/database/app_database.dart`) instead; once every
/// repository takes one, this file and `SqfliteAppDatabase.rawConnection` go
/// away.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  final SqfliteAppDatabase _appDatabase = SqfliteAppDatabase();

  Future<Database> get database => _appDatabase.rawConnection;
}
