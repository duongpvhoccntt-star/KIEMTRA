import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._client) {
    _user = _client?.auth.currentUser;
    _subscription = _client?.auth.onAuthStateChange.listen((state) {
      _user = state.session?.user;
      notifyListeners();
    });
  }

  final SupabaseClient? _client;
  StreamSubscription<AuthState>? _subscription;
  User? _user;
  bool _isBusy = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isBusy => _isBusy;
  bool get isConfigured => _client != null;
  String? get errorMessage => _errorMessage;
  String get displayName {
    final fullName = _user?.userMetadata?['full_name'] as String?;
    if (fullName != null && fullName.trim().isNotEmpty) return fullName;
    return _user?.email ?? 'Tài khoản';
  }

  Future<bool> signIn({required String email, required String password}) async {
    if (_client == null) {
      _errorMessage =
          'Supabase chưa được cấu hình. Hãy xem hướng dẫn trong README.';
      notifyListeners();
      return false;
    }
    return _runAuthAction(() async {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      _user = response.user;
    });
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (_client == null) {
      _errorMessage =
          'Supabase chưa được cấu hình. Hãy xem hướng dẫn trong README.';
      notifyListeners();
      return false;
    }
    return _runAuthAction(() async {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      if (response.session == null) {
        throw const AuthException(
          'Tài khoản đã được tạo nhưng Supabase đang yêu cầu xác nhận email.',
        );
      }
      _user = response.user;
    });
  }

  Future<void> signOut() async {
    if (_client == null) return;
    _isBusy = true;
    notifyListeners();
    try {
      await _client.auth.signOut();
      _user = null;
      _errorMessage = null;
    } on AuthException catch (error) {
      _errorMessage = _friendlyAuthError(error.message);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    if (_isBusy) return false;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (error) {
      _errorMessage = _friendlyAuthError(error.message);
      return false;
    } catch (_) {
      _errorMessage = 'Không thể kết nối Supabase. Vui lòng thử lại.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  String _friendlyAuthError(String message) {
    final value = message.toLowerCase();
    if (value.contains('invalid login credentials')) {
      return 'Email hoặc mật khẩu chưa đúng.';
    }
    if (value.contains('user already registered')) {
      return 'Email này đã được đăng ký.';
    }
    if (value.contains('password')) {
      return 'Mật khẩu chưa hợp lệ. Hãy dùng ít nhất 6 ký tự.';
    }
    if (value.contains('email')) {
      return 'Địa chỉ email chưa hợp lệ hoặc cần được kiểm tra lại.';
    }
    return message;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
