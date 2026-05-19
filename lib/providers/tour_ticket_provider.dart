import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/tour_ticket_model.dart';

class TourTicketProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<TourTicket> _tickets = [];
  bool _isLoading = false;

  List<TourTicket> get tickets => _tickets;
  bool get isLoading => _isLoading;

  List<TourTicket> ticketsForTour(int tourId) =>
      _tickets.where((t) => t.tourId == tourId).toList();

  Future<void> fetchTourTickets() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _client
          .from('tour_tickets')
          .select()
          .order('created_at', ascending: false);
      _tickets = (response as List)
          .map((e) => TourTicket.fromJson(e as Map<String, dynamic>))
          .toList();
      _logger.i('${_tickets.length} tur bileti yüklendi');
    } catch (e) {
      _logger.e('Tur bileti yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTourTicket(TourTicket ticket) async {
    try {
      await _client.from('tour_tickets').insert(ticket.toJson());
      await fetchTourTickets();
    } catch (e) {
      _logger.e('Tur bileti ekleme: $e');
      rethrow;
    }
  }

  Future<void> deleteTourTicket(dynamic id) async {
    try {
      final intId = int.tryParse(id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('tour_tickets').delete().eq('id', intId);
      _tickets.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      _logger.e('Tur bileti silme: $e');
      rethrow;
    }
  }
}
