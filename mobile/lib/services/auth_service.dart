import 'package:flutter/foundation.dart';
import '../core/constants/api_constants.dart';
import '../core/database/app_database.dart';
import '../core/network/api_client.dart';
import '../models/user_model.dart';

/// Manages local Offline-First personal profile as well as optional API Sign-In.
///
/// By default, the app launches directly in **Offline Personal Mode** using local
/// SQLite (`my_personal_app.db`), requiring no external server or PHP setup.
class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal() {
    _currentUser = defaultOfflineUser;
  }

  final ApiClient _api = ApiClient();

  static final UserModel defaultOfflineUser = UserModel(
    id: 1,
    username: 'mengtheth',
    email: 'mengtheth@ababank.com',
    fullName: 'Meng Theth',
    role: 'Small Business Loan Officer • ABA Bank',
    timezone: 'Asia/Phnom_Penh',
  );

  UserModel? _currentUser;
  bool _isAuthenticated = true; // Offline-first: ready immediately on startup
  bool _isOfflineMode = true;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  bool get isOfflineMode => _isOfflineMode;
  bool get isLoading => _isLoading;

  static const String demoUsername = 'mengtheth';
  static const String demoPassword = 'password123';

  /// Loads any customized local profile stored in SQLite `app_settings`.
  Future<void> loadLocalProfile() async {
    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.query('app_settings');
      if (rows.isEmpty) return;

      final map = {
        for (final r in rows) r['key'] as String: r['value'] as String,
      };
      _currentUser = UserModel(
        id: 1,
        username: map['username'] ?? defaultOfflineUser.username,
        email: map['email'] ?? defaultOfflineUser.email,
        fullName: map['fullName'] ?? defaultOfflineUser.fullName,
        role: map['role'] ?? defaultOfflineUser.role,
        timezone: map['timezone'] ?? defaultOfflineUser.timezone,
      );
      notifyListeners();
    } catch (e, st) {
      debugPrint('[AuthService] loadLocalProfile error: $e\n$st');
    }
  }

  /// Persists local profile edits (Name, Role, Email) inside SQLite.
  Future<void> updateLocalProfile({
    required String fullName,
    required String role,
    required String email,
  }) async {
    final db = await AppDatabase.instance.database;
    final entries = {
      'fullName': fullName.trim().isNotEmpty ? fullName.trim() : 'Meng Theth',
      'role': role.trim().isNotEmpty ? role.trim() : defaultOfflineUser.role,
      'email': email.trim(),
      'username': _currentUser?.username ?? 'mengtheth',
      'timezone': _currentUser?.timezone ?? 'Asia/Phnom_Penh',
    };

    for (final e in entries.entries) {
      await db.rawInsert(
        'INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)',
        [e.key, e.value],
      );
    }

    _currentUser = UserModel(
      id: _currentUser?.id ?? 1,
      username: entries['username']!,
      email: entries['email']!,
      fullName: entries['fullName'],
      role: entries['role']!,
      timezone: entries['timezone']!,
    );
    notifyListeners();
  }

  /// Enter 100% Offline Local SQLite Mode immediately (no server required).
  void enterOfflineMode() {
    _api.clearToken();
    _currentUser ??= defaultOfflineUser;
    _isOfflineMode = true;
    _isAuthenticated = true;
    notifyListeners();
  }

  /// Optional Sign in with username and password (if user connects to a remote API).
  Future<UserModel> login(String username, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _api.post(
        ApiConstants.authLogin,
        body: {'username': username, 'password': password},
      );

      final authResponse = AuthResponseModel.fromJson(response);
      _api.setToken(authResponse.token);
      _currentUser = authResponse.user;
      _isOfflineMode = false;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return _currentUser!;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  /// Optional Register new account.
  Future<UserModel> register(String username, String email, String password, {String? fullName}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _api.post(
        ApiConstants.authRegister,
        body: {
          'username': username,
          'email': email,
          'password': password,
          'fullName': fullName,
          'timezone': 'Asia/Phnom_Penh',
        },
      );

      final authResponse = AuthResponseModel.fromJson(response);
      _api.setToken(authResponse.token);
      _currentUser = authResponse.user;
      _isOfflineMode = false;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return _currentUser!;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<UserModel> loginDemoUser() async {
    return login(demoUsername, demoPassword);
  }

  void logout() {
    _api.clearToken();
    _isAuthenticated = false;
    notifyListeners();
  }
}
