import '../datasources/auth_remote_datasource.dart';
import '../models/app_user.dart';

class AuthRepository {
  AuthRepository(this._remote);

  final AuthRemoteDatasource _remote;

  Future<AppUser?> getCurrentUser() => _remote.getCurrentUser();

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) =>
      _remote.signIn(email: email, password: password);

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) =>
      _remote.signUp(fullName: fullName, email: email, password: password);

  Future<void> resetPassword(String email) => _remote.resetPassword(email);

  Future<void> signOut() => _remote.signOut();
}
