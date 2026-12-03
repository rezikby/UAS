import 'package:sqflite/sqflite.dart';

import '../core/password_hasher.dart';
import '../core/result.dart';
import '../models/app_user.dart';
import 'database_service.dart';

class AuthService {
  AuthService({DatabaseService? databaseService})
      : _databaseService = databaseService ?? DatabaseService.instance;

  final DatabaseService _databaseService;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<Result<AppUser>> login({
    required String username,
    required String password,
  }) async {
    final AppUser? user = await _databaseService.findUserByUsername(username);
    if (user == null || !PasswordHasher.verify(password, user.passwordHash)) {
      return const Result<AppUser>.failure('Username atau password tidak sesuai.');
    }
    _currentUser = user;
    return Result<AppUser>.success(user);
  }

  Future<Result<AppUser>> register({
    required String name,
    required String username,
    required String password,
  }) async {
    try {
      if (name.trim().length < 3) {
        return const Result<AppUser>.failure('Nama minimal 3 karakter.');
      }
      if (username.trim().length < 4) {
        return const Result<AppUser>.failure('Username minimal 4 karakter.');
      }
      if (password.length < 6) {
        return const Result<AppUser>.failure('Password minimal 6 karakter.');
      }

      final RegularUser user = RegularUser(
        name: name,
        username: username,
        passwordHash: PasswordHasher.hash(password),
      );
      final int id = await _databaseService.insertUser(user);
      user.id = id;
      _currentUser = user;
      return Result<AppUser>.success(user);
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        return const Result<AppUser>.failure('Username sudah digunakan.');
      }
      return const Result<AppUser>.failure('Registrasi gagal. Silakan coba lagi.');
    } on ArgumentError catch (error) {
      return Result<AppUser>.failure(error.message.toString());
    }
  }

  void logout() {
    _currentUser = null;
  }
}
