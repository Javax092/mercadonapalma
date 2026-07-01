import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/network/pocketbase_provider.dart';
import '../../features/auth/data/auth_repository.dart';
import '../models/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(pocketBaseProvider));
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

class AuthState {
  const AuthState({
    this.user,
    this.loading = false,
    this.error,
  });

  final AppUser? user;
  final bool loading;
  final String? error;

  AuthState copyWith({
    AppUser? user,
    bool? loading,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      loading: loading ?? this.loading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository)
      : super(AuthState(user: _repository.currentUser));

  final AuthRepository _repository;

  Future<void> login(String email, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final user = await _repository.login(email: email, password: password);
      state = AuthState(user: user);
    } on AppException catch (error) {
      state = state.copyWith(loading: false, error: error.message);
    }
  }

  Future<void> registerCompanyOwner({
    required String companyName,
    required String ownerName,
    required String email,
    required String password,
    String? document,
    String? phone,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final user = await _repository.registerCompanyOwner(
        companyName: companyName,
        ownerName: ownerName,
        email: email,
        password: password,
        document: document,
        phone: phone,
      );
      state = AuthState(user: user);
    } on AppException catch (error) {
      state = state.copyWith(loading: false, error: error.message);
    }
  }

  Future<void> createCompanyForCurrentUser({
    required String companyName,
    required String phone,
    required String city,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final user = await _repository.createCompanyForCurrentUser(
        companyName: companyName,
        phone: phone,
        city: city,
      );
      state = AuthState(user: user);
    } on AppException catch (error) {
      state = state.copyWith(loading: false, error: error.message);
    }
  }

  void logout() {
    _repository.logout();
    state = const AuthState();
  }
}
