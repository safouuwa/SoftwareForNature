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
      version: 4,
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await _createTables(db);
        await MockSeed.seed(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // v3 → v4 only adds the events.is_deleted column; migrate in place so
        // existing data is preserved instead of dropping everything.
        if (oldVersion >= 3) {
          await db.execute(
            'ALTER TABLE events ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0',
          );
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

    // Many-to-many: users ↔ groups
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
        is_deleted    INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Many-to-many: events ↔ tags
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
