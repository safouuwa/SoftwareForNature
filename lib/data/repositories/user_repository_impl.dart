import '../../domain/repositories/user_repository.dart';
import '../../models/user.dart';
import '../database_helper.dart';

class UserRepositoryImpl implements UserRepository {
  @override
  Future<List<User>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('users', orderBy: 'name');
    return rows.map(User.fromMap).toList();
  }
}
