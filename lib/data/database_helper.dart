import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'mock_seed.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dbPath = join(await getDatabasesPath(), 'softwarefornature.db');
    return openDatabase(
      dbPath,
      version: 6,
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await _createTables(db);
        await MockSeed.seed(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // From v3 onward we migrate in place to preserve existing data. The
        // column checks keep this idempotent even if branch history has left the
        // schema and user_version out of sync.
        if (oldVersion >= 3) {
          await _addColumnIfMissing(
            db, 'events', 'is_deleted', 'INTEGER NOT NULL DEFAULT 0',
          );
          // v4 → v5 adds events.created_at, backfilled from the start date.
          final added = await _addColumnIfMissing(
            db, 'events', 'created_at', 'TEXT',
          );
          if (added) {
            await db.execute(
              'UPDATE events SET created_at = startdate WHERE created_at IS NULL',
            );
          }
          // v5 → v6: rename placeholder groups, add new groups/categories/tags.
          if (oldVersion < 6) {
            await _migrateV6(db);
          }
          return;
        }
        await db.execute('PRAGMA foreign_keys = OFF');
        for (final t in [
          'comments', 'event_tags', 'events', 'tags',
          'categories', 'user_groups', 'groups', 'users',
        ]) {
          await db.execute('DROP TABLE IF EXISTS $t');
        }
        await db.execute('PRAGMA foreign_keys = ON');
        await _createTables(db);
        await MockSeed.seed(db);
      },
    );
  }

  Future<void> _migrateV6(Database db) async {
    // Rename the two placeholder groups in place.
    await db.execute("UPDATE groups SET name='Volcanology'   WHERE id=1 AND name='GROUP 1'");
    await db.execute("UPDATE groups SET name='Climate Watch' WHERE id=2 AND name='GROUP 2'");

    // Add new groups (skip if already present from a prior run).
    for (final g in [
      {'id': 3, 'name': 'Marine Research',     'color': 0xFF14B8A6},
      {'id': 4, 'name': 'Wildlife Survey',     'color': 0xFF22C55E},
      {'id': 5, 'name': 'Seismic Lab',         'color': 0xFFF59E0B},
      {'id': 6, 'name': 'Atmospheric Science', 'color': 0xFF3B82F6},
    ]) {
      await db.execute(
        'INSERT OR IGNORE INTO groups (id, name, color) VALUES (?, ?, ?)',
        [g['id'], g['name'], g['color']],
      );
    }

    // Assign users to new groups.
    for (final m in [
      [1, 3], [3, 3], [2, 4], [4, 4],
      [1, 5], [4, 5], [2, 6], [3, 6],
    ]) {
      await db.execute(
        'INSERT OR IGNORE INTO user_groups (user_id, group_id) VALUES (?, ?)',
        m,
      );
    }

    // Rename category 1 and add new categories.
    await db.execute("UPDATE categories SET name='Geology' WHERE id=1 AND name='Nature'");
    for (final c in [
      {'id': 4, 'name': 'Marine',    'icon_path': 'assets/icons/nature.png'},
      {'id': 5, 'name': 'Hydrology', 'icon_path': 'assets/icons/nature.png'},
      {'id': 6, 'name': 'Wildfire',  'icon_path': 'assets/icons/nature.png'},
    ]) {
      await db.execute(
        'INSERT OR IGNORE INTO categories (id, name, icon_path) VALUES (?, ?, ?)',
        [c['id'], c['name'], c['icon_path']],
      );
    }

    // Add new tags.
    for (final t in [
      {'id': 7,  'name': 'flood'},
      {'id': 8,  'name': 'eruption'},
      {'id': 9,  'name': 'seismic'},
      {'id': 10, 'name': 'endangered'},
      {'id': 11, 'name': 'drought'},
      {'id': 12, 'name': 'migration'},
    ]) {
      await db.execute(
        'INSERT OR IGNORE INTO tags (id, name) VALUES (?, ?)',
        [t['id'], t['name']],
      );
    }
  }

  /// Adds [column] to [table] only if it isn't already present. Returns whether
  /// the column was added. Guards against re-running migrations on a schema that
  /// already has the column (e.g. after switching branches).
  Future<bool> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final info = await db.rawQuery("PRAGMA table_info('$table')");
    final exists = info.any((row) => row['name'] == column);
    if (exists) return false;
    await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    return true;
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
