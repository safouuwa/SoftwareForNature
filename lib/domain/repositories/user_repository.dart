import '../../models/user.dart';

abstract interface class UserRepository {
  Future<List<User>> getAll();
}
