import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide DatabaseExecutor;
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    as sql
    show DatabaseExecutor;
import '../mock_seed.dart';

typedef Row = Map<String, Object?>;

class ConflictResolution {
  const ConflictResolution._(this.name);

  final String name;

  static const ConflictResolution abort = ConflictResolution._('abort');
  static const ConflictResolution ignore = ConflictResolution._('ignore');
  static const ConflictResolution replace = ConflictResolution._('replace');

  @override
  String toString() => 'ConflictResolution.$name';
}

abstract interface class DatabaseExecutor {
  Future<List<Row>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  });
  Future<List<Row>> rawQuery(String sql, [List<Object?>? arguments]);
  Future<int> insert(String table, Row values, {ConflictResolution? conflict});
  Future<int> update(
    String table,
    Row values, {
    String? where,
    List<Object?>? whereArgs,
  });
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs});
  Future<void> execute(String sql, [List<Object?>? arguments]);
}

abstract interface class DatabaseBatch {
  void insert(String table, Row values, {ConflictResolution? conflict});
  Future<void> commit({bool noResult});
}

abstract interface class AppDatabase implements DatabaseExecutor {
  Future<void> open();
  Future<T> transaction<T>(Future<T> Function(DatabaseExecutor txn) action);
  DatabaseBatch batch();
  Future<void> close();
}

class SqfliteAppDatabase implements AppDatabase {
  Database? _db;
  Future<Database>? _opening;

  Future<Database> _ensureOpen() async {
    return _db ??= await (_opening ??= _open());
  }

  @override
  Future<void> open() => _ensureOpen();

  @override
  Future<List<Row>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = await _ensureOpen();
    return db.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<List<Row>> rawQuery(String sql, [List<Object?>? arguments]) async {
    final db = await _ensureOpen();
    return db.rawQuery(sql, arguments);
  }

  @override
  Future<int> insert(
    String table,
    Row values, {
    ConflictResolution? conflict,
  }) async {
    final db = await _ensureOpen();
    return db.insert(table, values, conflictAlgorithm: _toAlgorithm(conflict));
  }

  @override
  Future<int> update(
    String table,
    Row values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await _ensureOpen();
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await _ensureOpen();
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    final db = await _ensureOpen();
    await db.execute(sql, arguments);
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function(DatabaseExecutor txn) action,
  ) async {
    final db = await _ensureOpen();
    return db.transaction((txn) => action(_SqfliteExecutor(txn)));
  }

  @override
  DatabaseBatch batch() {
    final db = _db;
    if (db == null) {
      throw StateError('open() must complete before batch() is called.');
    }
    return _SqfliteBatch(db.batch());
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
    _opening = null;
  }

  Future<Database> get rawConnection => _ensureOpen();

  static const Map<ConflictResolution, ConflictAlgorithm> _algorithms = {
    ConflictResolution.abort: ConflictAlgorithm.abort,
    ConflictResolution.ignore: ConflictAlgorithm.ignore,
    ConflictResolution.replace: ConflictAlgorithm.replace,
  };

  static ConflictAlgorithm? _toAlgorithm(ConflictResolution? conflict) =>
      conflict == null ? null : _algorithms[conflict];

  Future<Database> _open() async {
    final dbPath = join(await getDatabasesPath(), 'softwarefornature.db');
    return openDatabase(
      dbPath,
      version: 1,
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await _createTables(db);
        await MockSeed.seed(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id   INTEGER PRIMARY KEY,
        name TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE groups (
        id    INTEGER PRIMARY KEY,
        name  TEXT    NOT NULL,
        color INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_groups (
        id       INTEGER PRIMARY KEY,
        user_id  INTEGER NOT NULL REFERENCES users(id),
        group_id INTEGER NOT NULL REFERENCES groups(id),
        UNIQUE (user_id, group_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id        INTEGER PRIMARY KEY,
        name      TEXT    NOT NULL,
        icon_path TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id   INTEGER PRIMARY KEY,
        name TEXT    NOT NULL UNIQUE
      )
    ''');

    await db.execute('''
      CREATE TABLE events (
        id            INTEGER PRIMARY KEY,
        title         TEXT    NOT NULL,
        description   TEXT    NOT NULL,
        category_id   INTEGER NOT NULL REFERENCES categories(id),
        startdate     TEXT    NOT NULL,
        enddate       TEXT    NOT NULL,
        mediapath     TEXT    NOT NULL DEFAULT '',
        created_by_id INTEGER NOT NULL REFERENCES users(id),
        group_id      INTEGER NOT NULL REFERENCES groups(id),
        lat           TEXT    NOT NULL,
        lng           TEXT    NOT NULL,
        is_deleted    INTEGER NOT NULL DEFAULT 0,
        created_at    TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE event_tags (
        id       INTEGER PRIMARY KEY,
        event_id INTEGER NOT NULL REFERENCES events(id),
        tag_id   INTEGER NOT NULL REFERENCES tags(id),
        UNIQUE (event_id, tag_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE comments (
        id        INTEGER PRIMARY KEY,
        text      TEXT    NOT NULL,
        author_id INTEGER NOT NULL REFERENCES users(id),
        timestamp TEXT    NOT NULL,
        event_id  INTEGER NOT NULL REFERENCES events(id)
      )
    ''');
  }
}

class _SqfliteExecutor implements DatabaseExecutor {
  _SqfliteExecutor(this._executor);

  final sql.DatabaseExecutor _executor;

  @override
  Future<List<Row>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) {
    return _executor.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<List<Row>> rawQuery(String sql, [List<Object?>? arguments]) =>
      _executor.rawQuery(sql, arguments);

  @override
  Future<int> insert(String table, Row values, {ConflictResolution? conflict}) {
    return _executor.insert(
      table,
      values,
      conflictAlgorithm: SqfliteAppDatabase._toAlgorithm(conflict),
    );
  }

  @override
  Future<int> update(
    String table,
    Row values, {
    String? where,
    List<Object?>? whereArgs,
  }) => _executor.update(table, values, where: where, whereArgs: whereArgs);

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) =>
      _executor.delete(table, where: where, whereArgs: whereArgs);

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _executor.execute(sql, arguments);
}

class _SqfliteBatch implements DatabaseBatch {
  _SqfliteBatch(this._batch);

  final Batch _batch;

  @override
  void insert(String table, Row values, {ConflictResolution? conflict}) {
    _batch.insert(
      table,
      values,
      conflictAlgorithm: SqfliteAppDatabase._toAlgorithm(conflict),
    );
  }

  @override
  Future<void> commit({bool noResult = false}) =>
      _batch.commit(noResult: noResult);
}
