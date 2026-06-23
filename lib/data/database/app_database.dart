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
