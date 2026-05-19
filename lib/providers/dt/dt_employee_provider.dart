import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/employee_model.dart';

class DtEmployeeProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<Employee> _employees = [];
  bool _isLoading = false;

  List<Employee> get employees => _employees;
  List<Employee> get drivers => _employees.where((e) => e.role == 'driver' && e.isActive).toList();
  List<Employee> get guides => _employees.where((e) => e.role == 'guide' && e.isActive).toList();
  bool get isLoading => _isLoading;

  Future<void> fetchEmployees() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _client
          .from('dt_employees')
          .select()
          .order('name');
      _employees = (response as List)
          .map((e) => Employee.fromJson(e as Map<String, dynamic>))
          .toList();
      _logger.i('${_employees.length} çalışan yüklendi');
    } catch (e) {
      _logger.e('Çalışan yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addEmployee(Employee employee) async {
    try {
      await _client.from('dt_employees').insert(employee.toJson());
      await fetchEmployees();
    } catch (e) {
      _logger.e('Çalışan ekleme: $e');
      rethrow;
    }
  }

  Future<void> updateEmployee(Employee employee) async {
    try {
      final intId = int.tryParse(employee.id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('dt_employees').update(employee.toJson()).eq('id', intId);
      await fetchEmployees();
    } catch (e) {
      _logger.e('Çalışan güncelleme: $e');
      rethrow;
    }
  }

  Future<void> deleteEmployee(dynamic id) async {
    try {
      final intId = int.tryParse(id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('dt_employees').delete().eq('id', intId);
      _employees.removeWhere((e) => e.id == id);
      notifyListeners();
    } catch (e) {
      _logger.e('Çalışan silme: $e');
      rethrow;
    }
  }
}


