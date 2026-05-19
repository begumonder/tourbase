import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/company_model.dart';

class CompanyProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<Company> _companies = [];
  bool _isLoading = false;
  String? _error;

  List<Company> get companies => _companies;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchCompanies() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _client
          .from('companies')
          .select('*, profiles(count), tickets(count)')
          .order('name');
      _companies = (response as List)
          .map((e) => Company.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _error = e.toString();
      _logger.e('Firma yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createCompany({
    required String name,
    required String planType,
    DateTime? subscriptionEndDate,
  }) async {
    try {
      final data = <String, dynamic>{
        'name': name,
        'status': 'active',
        'plan_type': planType,
      };
      if (subscriptionEndDate != null) {
        data['subscription_end_date'] = subscriptionEndDate.toIso8601String();
      }
      await _client.from('companies').insert(data);
      await fetchCompanies();
    } catch (e) {
      _logger.e('Firma oluşturma: $e');
      rethrow;
    }
  }

  Future<void> updateCompany(
    int id, {
    String? name,
    String? status,
    String? planType,
    DateTime? subscriptionEndDate,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (status != null) data['status'] = status;
      if (planType != null) data['plan_type'] = planType;
      if (subscriptionEndDate != null) {
        data['subscription_end_date'] = subscriptionEndDate.toIso8601String();
      }
      await _client.from('companies').update(data).eq('id', id);
      await fetchCompanies();
    } catch (e) {
      _logger.e('Firma güncelleme: $e');
      rethrow;
    }
  }

  Future<void> toggleCompanyStatus(int id, String currentStatus) async {
    final newStatus = currentStatus == 'active' ? 'passive' : 'active';
    await updateCompany(id, status: newStatus);
  }

  Future<void> deleteCompany(int id) async {
    try {
      await _client.from('companies').delete().eq('id', id);
      await fetchCompanies();
    } catch (e) {
      _logger.e('Firma silme: $e');
      rethrow;
    }
  }
}
