import '../../models/tag.dart';

abstract interface class TagRepository {
  Future<List<Tag>> getAll();

  /// Returns the existing tag named [name], or creates it if missing.
  Future<Tag> create(String name);
}
