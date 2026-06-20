import '../../domain/repositories/category_repository.dart';
import '../../models/category.dart';
import '../database_helper.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  @override
  Future<List<Category>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('categories', orderBy: 'name');
    return rows.map(Category.fromMap).toList();
  }

  @override
  Future<Category> getById(int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('categories', orderBy: 'name', where: 'id == $id');
    return rows.map(Category.fromMap).first;
  }
}
