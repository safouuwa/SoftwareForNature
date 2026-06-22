import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../domain/repositories/tag_repository.dart';
import '../../models/tag.dart';
import '../database_helper.dart';

class TagRepositoryImpl implements TagRepository {
  @override
  Future<List<Tag>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('tags', orderBy: 'name');
    return rows.map(Tag.fromMap).toList();
  }

  @override
  Future<Tag> create(String name) async {
    final db = await DatabaseHelper.instance.database;
    final id = await db.insert(
      'tags',
      {'name': name},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    if (id != 0) return Tag(id: id, name: name);
    // Name already existed (UNIQUE conflict) — fetch the existing row.
    final rows =
        await db.query('tags', where: 'name = ?', whereArgs: [name], limit: 1);
    return Tag.fromMap(rows.first);
  }
}
