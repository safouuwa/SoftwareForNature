import '../../models/category.dart';

abstract interface class CategoryRepository {
  Future<List<Category>> getAll();
}
