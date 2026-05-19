import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/app_config.dart';
import 'package:logger/logger.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final _logger = Logger();
  SupabaseClient get client => Supabase.instance.client;

  // ── AUTH ──────────────────────────────────────────────────────────────────
  User? get currentUser => client.auth.currentUser;
  bool get isAuthenticated => currentUser != null;

  Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth
        .signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  // ── PROFILES ──────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      return await client
          .from('profiles')
          .select('*, companies(name)')
          .eq('id', userId)
          .single();
    } catch (e) {
      _logger.e('getProfile: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getProfilesByCompany(int companyId) async {
    try {
      final response = await client
          .from('profiles')
          .select()
          .eq('company_id', companyId)
          .order('email');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      _logger.e('getProfilesByCompany: $e');
      rethrow;
    }
  }

  // ── COMPANIES ─────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getCompanies() async {
    try {
      final response = await client.from('companies').select().order('name');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      _logger.e('getCompanies: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createCompany(Map<String, dynamic> data) async {
    try {
      final response =
          await client.from('companies').insert(data).select().single();
      return response;
    } catch (e) {
      _logger.e('createCompany: $e');
      rethrow;
    }
  }

  Future<void> updateCompany(int id, Map<String, dynamic> data) async {
    try {
      await client.from('companies').update(data).eq('id', id);
    } catch (e) {
      _logger.e('updateCompany: $e');
      rethrow;
    }
  }

  // ── TICKETS ───────────────────────────────────────────────────────────────
  // RLS otomatik olarak company_id filtreler
  Future<List<Map<String, dynamic>>> getTickets() async {
    try {
      final response = await client
          .from('tickets')
          .select()
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      _logger.e('getTickets: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> addTicket(Map<String, dynamic> data) async {
    try {
      // company_id JWT'den otomatik eklenmeli (RLS policy)
      final response =
          await client.from('tickets').insert(data).select().single();
      _logger.i('Bilet eklendi: ${data['ticket_no']}');
      return response;
    } catch (e) {
      _logger.e('addTicket: $e');
      rethrow;
    }
  }

  Future<void> updateTicket(int id, Map<String, dynamic> data) async {
    try {
      await client.from('tickets').update(data).eq('id', id);
    } catch (e) {
      _logger.e('updateTicket: $e');
      rethrow;
    }
  }

  Future<void> deleteTicket(int id) async {
    try {
      await client.from('tickets').delete().eq('id', id);
    } catch (e) {
      _logger.e('deleteTicket: $e');
      rethrow;
    }
  }

  Future<String> getNextTicketNo() async {
    try {
      final response = await client
          .from('tickets')
          .select('ticket_no')
          .order('id', ascending: false)
          .limit(1)
          .maybeSingle();
      if (response == null) return '001';
      final last = int.tryParse(response['ticket_no'].toString()) ?? 0;
      return (last + 1).toString().padLeft(3, '0');
    } catch (e) {
      return '001';
    }
  }

  // ── STATS (SuperAdmin) ────────────────────────────────────────────────────
  Future<Map<String, int>> getGlobalStats() async {
    try {
      final ticketsResp = await client
          .from('tickets')
          .select('*', const FetchOptions(count: CountOption.exact));
      final companiesResp = await client
          .from('companies')
          .select('*', const FetchOptions(count: CountOption.exact));
      final usersResp = await client
          .from('profiles')
          .select('*', const FetchOptions(count: CountOption.exact));
      return {
        'tickets': ticketsResp.count ?? 0,
        'companies': companiesResp.count ?? 0,
        'users': usersResp.count ?? 0,
      };
    } catch (e) {
      _logger.e('getGlobalStats: $e');
      return {'tickets': 0, 'companies': 0, 'users': 0};
    }
  }

  // ── KULLANICI OLUŞTUR (Super Admin) ───────────────────────────────────────
  Future<void> createCompanyUser({
    required String email,
    required String password,
    required int companyId,
    required String role,
  }) async {
    try {
      // 1. Supabase'in kendi Güvenli REST API'sini kullanarak kullanıcıyı oluştur
      // Bu, şifreleme uyuşmazlığını (Invalid login credentials) tamamen çözer.
      final url = Uri.parse('${AppConfig.supabaseUrl}/auth/v1/signup');
      final response = await http.post(
        url,
        headers: {
          'apikey': AppConfig.supabaseAnonKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        final userId = data['user'] != null ? data['user']['id'] : data['id'];

        if (userId == null) {
          throw Exception('Kullanıcı ID\'si alınamadı. Yanıt: ${response.body}');
        }

        // 2. Yeni RPC ile RLS'i atlayarak profili ata
        await client.rpc('assign_company_to_user', params: {
          'p_user_id': userId,
          'p_email': email,
          'p_company_id': companyId,
          'p_role': role,
        });

        _logger.i('Kullanıcı başarıyla oluşturuldu: $email');
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['msg'] ?? 'Kullanıcı oluşturulamadı');
      }
    } catch (e) {
      _logger.e('createCompanyUser hatası: $e');
      rethrow;
    }
  }
}
