import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../models/user.dart';

enum AuthStatus { unknown, loggedOut, loggedIn }

class AuthState {
  const AuthState(this.status, [this.user]);
  final AuthStatus status;
  final User? user;
}

final repositoryProvider = Provider(
  (ref) => AuthRepository(const TokenStorage()),
);
final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  AuthRepository get repo => ref.read(repositoryProvider);
  @override
  AuthState build() => const AuthState(AuthStatus.unknown);
  void updateStore(Map<String, dynamic> store) {
    final user = state.user;
    if (user?.role == Role.owner) {
      state = AuthState(AuthStatus.loggedIn, user!.withStore(store));
    }
  }

  Future<void> _discardRejectedToken() async {
    try {
      await repo.logout();
    } catch (_) {
      // Stay signed out. Any remaining token is rechecked on next launch.
    }
  }

  Future<void> restore() async {
    User? user;
    try {
      user = await repo.restore();
    } on ApiException catch (e) {
      if (e.rejected && ref.mounted) await _discardRejectedToken();
    } catch (_) {
      user = null;
    }
    if (ref.mounted) {
      state = user == null
          ? const AuthState(AuthStatus.loggedOut)
          : AuthState(AuthStatus.loggedIn, user);
    }
  }

  Future<void> _submit(String action, Map<String, String> data) async {
    final user = await repo.authenticate(action, data);
    state = AuthState(AuthStatus.loggedIn, user);
  }

  Future<void> login(Map<String, String> data) => _submit('login', data);
  Future<void> register(Map<String, String> data) => _submit('register', data);
  Future<void> logout() async {
    await repo.logout();
    state = const AuthState(AuthStatus.loggedOut);
  }

  Future<bool> ping(Role role) async {
    final session = state;
    try {
      return await repo.ping(role);
    } on ApiException catch (e) {
      if (e.rejected &&
          ref.mounted &&
          identical(state, session) &&
          session.user?.role == role) {
        await _discardRejectedToken();
        if (ref.mounted && identical(state, session)) {
          state = const AuthState(AuthStatus.loggedOut);
        }
      }
      return false;
    }
  }
}
