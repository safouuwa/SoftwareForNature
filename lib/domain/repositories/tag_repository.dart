import '../../models/tag.dart';

abstract interface class TagRepository {
  Future<List<Tag>> getAll();

  Future<Tag> create(String name);
}
