import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ticket_model.dart';

class TicketProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<Ticket> _tickets = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';

  List<Ticket> get tickets => _tickets;
  List<Ticket> get onlineTickets => _tickets.where((t) => t.ticketType == 'online').toList();
  List<Ticket> get manualTickets => _tickets.where((t) => t.ticketType == 'manual').toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Ticket> get filteredTickets {
    final online = onlineTickets;
    if (_searchQuery.isEmpty) return online;
    final q = _searchQuery.toLowerCase();
    return online.where((t) =>
      t.customerName.toLowerCase().contains(q) ||
      t.ticketNo.contains(q) ||
      t.tourType.toLowerCase().contains(q) ||
      t.hotel.toLowerCase().contains(q),
    ).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Tenant-aware: RLS handles filtering by company_id automatically
  Future<void> fetchTickets() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _client
          .from('tickets')
          .select()
          .order('created_at', ascending: false);
      _tickets = (response as List)
          .map((e) => Ticket.fromJson(e as Map<String, dynamic>))
          .toList();
      _logger.i('${_tickets.length} bilet yüklendi');
    } catch (e) {
      _error = e.toString();
      _logger.e('Bilet yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> getNextTicketNo() async {
    try {
      final response = await _client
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

  Future<Ticket> addTicket(Ticket ticket) async {
    try {
      final response = await _client
          .from('tickets')
          .insert(ticket.toJson())
          .select()
          .single();
      final newTicket = Ticket.fromJson(response);
      _tickets.insert(0, newTicket);
      notifyListeners();
      return newTicket;
    } catch (e) {
      _logger.e('Bilet ekleme: $e');
      rethrow;
    }
  }

  Future<void> updateTicket(Ticket ticket) async {
    try {
      final intId = int.tryParse(ticket.id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('tickets').update({
        'musteri_adi': ticket.customerName,
        'tur': ticket.tourType,
        'otel': ticket.hotel,
        'tarih': ticket.date,
        'telefon': ticket.phone,
        'pax': ticket.pax,
        'pickup': ticket.pickupPlace,
        'balance': ticket.balance,
        'currency': ticket.currency,
        'not_alani': ticket.notes,
      }).eq('id', intId);
      final idx = _tickets.indexWhere((t) => t.id == ticket.id);
      if (idx != -1) {
        _tickets[idx] = ticket;
        notifyListeners();
      }
    } catch (e) {
      _logger.e('Bilet güncelleme: $e');
      rethrow;
    }
  }

  Future<void> deleteTicket(dynamic id) async {
    try {
      final intId = int.tryParse(id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('tickets').delete().eq('id', intId);
      _tickets.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      _logger.e('Bilet silme: $e');
      rethrow;
    }
  }

  // SuperAdmin: tüm firmaların biletleri (service_role key ile çağrılmalı)
  Future<Map<String, dynamic>> getGlobalStats() async {
    try {
      final total = await _client
          .from('tickets')
          .select('*', const FetchOptions(count: CountOption.exact));
      final companies = await _client
          .from('companies')
          .select('*', const FetchOptions(count: CountOption.exact));
      return {
        'total_tickets': total.count ?? 0,
        'total_companies': companies.count ?? 0,
      };
    } catch (e) {
      _logger.e('Global stats: $e');
      return {'total_tickets': 0, 'total_companies': 0};
    }
  }
}