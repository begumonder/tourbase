import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/payment_model.dart';

class DtPaymentProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<Payment> _payments = [];
  bool _isLoading = false;

  List<Payment> get payments => _payments;
  bool get isLoading => _isLoading;

  List<Payment> paymentsForAgency(int agencyId) =>
      _payments.where((p) => p.agencyId == agencyId).toList();

  Map<String, double> totalPaidForAgency(int agencyId) {
    final agencyPayments = paymentsForAgency(agencyId);
    final Map<String, double> totals = {};
    for (final p in agencyPayments) {
      totals[p.currency] = (totals[p.currency] ?? 0) + p.amount;
    }
    return totals;
  }

  Future<void> fetchPayments() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _client
          .from('dt_payments')
          .select()
          .order('created_at', ascending: false);
      _payments = (response as List)
          .map((e) => Payment.fromJson(e as Map<String, dynamic>))
          .toList();
      _logger.i('${_payments.length} ödeme yüklendi');
    } catch (e) {
      _logger.e('Ödeme yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addPayment(Payment payment) async {
    try {
      await _client.from('dt_payments').insert(payment.toJson());
      await fetchPayments();
    } catch (e) {
      _logger.e('Ödeme ekleme: $e');
      rethrow;
    }
  }

  Future<void> deletePayment(dynamic id) async {
    try {
      final intId = int.tryParse(id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('dt_payments').delete().eq('id', intId);
      _payments.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      _logger.e('Ödeme silme: $e');
      rethrow;
    }
  }
}


