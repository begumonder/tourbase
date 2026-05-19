import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:logger/logger.dart';

enum UserRole { superAdmin, companyAdmin, staff, unknown }

enum CompanyType { tourbase, dt, unknown }

class AuthUser {
  final String id;
  final String email;
  final UserRole role;
  final int? companyId;
  final String? companyName;
  final CompanyType companyType;

  const AuthUser({
    required this.id,
    required this.email,
    required this.role,
    this.companyId,
    this.companyName,
    this.companyType = CompanyType.unknown,
  });
}

class AuthProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  AuthUser? _currentUser;
  bool _isLoading = false;
  String? _error;

  AuthUser? get currentUser => _currentUser;
  bool _isInitDone = false;
  bool get isInitDone => _isInitDone;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;
  bool get isSuperAdmin => _currentUser?.role == UserRole.superAdmin;
  bool get isCompanyAdmin => _currentUser?.role == UserRole.companyAdmin;
  bool get isDtCompany => _currentUser?.companyType == CompanyType.dt;

  AuthProvider() {
    _init();
  }

  void _init() {
    _client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      if (event == AuthChangeEvent.signedIn) {
        _loadUserProfile(data.session?.user);
      } else if (event == AuthChangeEvent.signedOut) {
        _currentUser = null;
        notifyListeners();
      }
    });

    // Check existing session
    final session = _client.auth.currentSession;
    if (session != null) {
      _loadUserProfile(session.user);
    } else {
      _isInitDone = true;
      notifyListeners();
    }
  }

  Future<void> _loadUserProfile(User? user) async {
    if (user == null) {
      _isInitDone = true;
      notifyListeners();
      return;
    }
    try {
      // Önce TourBase profilini kontrol et
      final profile = await _client
          .from('profiles')
          .select('*, companies(name)')
          .eq('id', user.id)
          .maybeSingle();

      if (profile != null) {
        final roleStr = profile['role']?.toString() ?? '';
        UserRole role;
        switch (roleStr) {
          case 'super_admin':
            role = UserRole.superAdmin;
            break;
          case 'company_admin':
            role = UserRole.companyAdmin;
            break;
          case 'staff':
            role = UserRole.staff;
            break;
          default:
            role = UserRole.unknown;
        }

        _currentUser = AuthUser(
          id: user.id,
          email: user.email ?? '',
          role: role,
          companyId: profile['company_id'] != null
              ? int.tryParse(profile['company_id'].toString())
              : null,
          companyName: profile['companies'] != null
              ? profile['companies']['name']?.toString()
              : null,
          companyType: CompanyType.tourbase,
        );
      } else {
        // Drugaya Turtsiya (DT) profilini kontrol et
        final dtProfile = await _client
            .from('dt_profiles')
            .select('*, dt_companies(name)')
            .eq('id', user.id)
            .maybeSingle();

        if (dtProfile != null) {
          final roleStr = dtProfile['role']?.toString() ?? '';
          UserRole role;
          switch (roleStr) {
            case 'company':
            case 'company_admin':
              role = UserRole.companyAdmin;
              break;
            default:
              role = UserRole.staff;
          }

          _currentUser = AuthUser(
            id: user.id,
            email: user.email ?? '',
            role: role,
            companyId: dtProfile['company_id'] != null
                ? int.tryParse(dtProfile['company_id'].toString())
                : null,
            companyName: dtProfile['dt_companies'] != null
                ? dtProfile['dt_companies']['name']?.toString()
                : null,
            companyType: CompanyType.dt,
          );
        }
      }
      
      _isInitDone = true;
      notifyListeners();
    } catch (e) {
      _logger.e('Profil yükleme hatası: $e');
      _error = e.toString();
      _isInitDone = true;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user != null) {
        await _loadUserProfile(response.user);
        return true;
      }
      return false;
    } on AuthException catch (e) {
      _error = e.message;
      _logger.e('Auth hatası: ${e.message}');
      return false;
    } catch (e) {
      _error = e.toString();
      _logger.e('Giriş hatası: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    _currentUser = null;
    notifyListeners();
  }
}