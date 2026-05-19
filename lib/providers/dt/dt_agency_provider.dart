import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/agency_model.dart';

class DtAgencyProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<Agency> _agencies = [];
  bool _isLoading = false;
  String? _error;

  List<Agency> get agencies => _agencies;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Sadece aktif olan acentaları bilet keserken göstermek için
  List<Agency> get activeAgencies =>
      _agencies.where((a) => a.isActive).toList();

  Future<void> fetchAgencies() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _client.from('dt_agencies').select().order('name');

      _agencies = (response as List)
          .map((e) => Agency.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _error = e.toString();
      _logger.e('Acenta yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createAgency(String name, int companyId) async {
    try {
      final data = {
        'name': name,
        'company_id': companyId,
        'is_active': true,
      };
      await _client.from('dt_agencies').insert(data);
      await fetchAgencies();
    } catch (e) {
      _logger.e('Acenta oluşturma: $e');
      rethrow;
    }
  }

  Future<void> updateAgency(int id, {String? name, bool? isActive}) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (isActive != null) data['is_active'] = isActive;

      await _client.from('dt_agencies').update(data).eq('id', id);
      await fetchAgencies();
    } catch (e) {
      _logger.e('Acenta güncelleme: $e');
      rethrow;
    }
  }

  Future<void> deleteAgency(int id) async {
    try {
      await _client.from('dt_agencies').delete().eq('id', id);
      await fetchAgencies();
    } catch (e) {
      _logger.e('Acenta silme: $e');
      rethrow;
    }
  }
}


