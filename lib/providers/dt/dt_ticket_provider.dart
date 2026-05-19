import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/ticket_model.dart';

class DtTicketProvider extends ChangeNotifier {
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

  // online + manual biletler (web_pending hariç), bilet nosuna göre azalan sırada
  List<Ticket> get visibleTickets {
    final list = _tickets
        .where((t) => t.ticketType == 'online' || t.ticketType == 'manual')
        .toList();
    list.sort((a, b) {
      final na = int.tryParse(a.ticketNo) ?? 0;
      final nb = int.tryParse(b.ticketNo) ?? 0;
      return nb.compareTo(na);
    });
    return list;
  }

  List<Ticket> get filteredTickets {
    final visible = visibleTickets;
    if (_searchQuery.isEmpty) return visible;
    final q = _searchQuery.toLowerCase();
    return visible.where((t) =>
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
      final raw = await _client
          .from('dt_tickets')
          .select()
          .order('created_at', ascending: false);
      final rows = raw as List;
      _tickets = rows.fold<List<Ticket>>([], (acc, e) {
        try {
          acc.add(Ticket.fromJson(e as Map<String, dynamic>));
        } catch (err) {
          _logger.e('Bilet parse hatası (id=${e['id']}): $err');
        }
        return acc;
      });
      _logger.i('${_tickets.length} / ${rows.length} bilet yüklendi');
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
          .from('dt_tickets')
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
      final json = ticket.toJson();
      // toJson() skips ticket_type when it's 'online'; always include it for DT
      json['ticket_type'] = ticket.ticketType;
      final response = await _client
          .from('dt_tickets')
          .insert(json)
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
      await _client.from('dt_tickets').update({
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
      await _client.from('dt_tickets').delete().eq('id', intId);
      _tickets.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      _logger.e('Bilet silme: $e');
      rethrow;
    }
  }

  String _translateWpText(String text) {
    if (text.isEmpty) return text;
    
    // WooCommerce Order Statuses
    if (text == 'processing') return 'Processing';
    if (text == 'completed') return 'Completed';
    if (text == 'pending') return 'Pending';
    if (text == 'cancelled') return 'Cancelled';
    if (text == 'on-hold') return 'On Hold';
    if (text == 'refunded') return 'Refunded';
    if (text == 'failed') return 'Failed';

    // Variations / Russian terms
    String translated = text;
    translated = translated.replaceAll(RegExp(r'Взрослый', caseSensitive: false), 'Adult');
    translated = translated.replaceAll(RegExp(r'Детский', caseSensitive: false), 'Child');
    translated = translated.replaceAll(RegExp(r'Младенец', caseSensitive: false), 'Baby');
    translated = translated.replaceAll(RegExp(r'Дайвинг', caseSensitive: false), 'Diving');
    translated = translated.replaceAll(RegExp(r'в обработке', caseSensitive: false), 'Processing');
    translated = translated.replaceAll(RegExp(r'выполнен', caseSensitive: false), 'Completed');
    
    // Additional tours
    translated = translated.replaceAll(RegExp(r'параглайдинг', caseSensitive: false), 'Paragliding');
    translated = translated.replaceAll(RegExp(r'памуккале', caseSensitive: false), 'Pamukkale');
    translated = translated.replaceAll(RegExp(r'сафари', caseSensitive: false), 'Safari');
    translated = translated.replaceAll(RegExp(r'яхт(а|у)?', caseSensitive: false), 'Boat Trip');
    translated = translated.replaceAll(RegExp(r'каппадоки(я|и)', caseSensitive: false), 'Cappadocia');
    translated = translated.replaceAll(RegExp(r'аквапарк', caseSensitive: false), 'Aquapark');
    translated = translated.replaceAll(RegExp(r'хамам|баня', caseSensitive: false), 'Turkish Bath');
    translated = translated.replaceAll(RegExp(r'рафтинг', caseSensitive: false), 'Rafting');
    translated = translated.replaceAll(RegExp(r'экскурси(я|и)', caseSensitive: false), 'Tour');
    
    return translated;
  }

  Future<List<Ticket>> fetchPendingWordPressTickets(int companyId) async {
    try {
      final response = await Supabase.instance.client
          .from('dt_tickets')
          .select()
          .eq('company_id', companyId)
          .eq('ticket_type', 'web_pending')
          .order('created_at', ascending: false);

      final List<Ticket> pendingTickets = [];
      for (var row in response) {
        final t = Ticket.fromJson(row);
        pendingTickets.add(t.copyWith(
          tourType: _translateWpText(t.tourType),
          customerName: t.customerName.isNotEmpty ? t.customerName : 'Bilinmiyor',
        ));
      }
      return pendingTickets;
    } catch (e) {
      _logger.e('Webhook biletlerini çekerken hata: $e');
      throw Exception('Web siparişleri çekilemedi: $e');
    }
  }

  // Bilet onaylandıktan sonra bekleyen web biletini silmek için yardımcı metod
  Future<void> deletePendingWebTicket(dynamic id) async {
    try {
      await Supabase.instance.client
          .from('dt_tickets')
          .delete()
          .eq('id', id);
    } catch (e) {
      _logger.e('Bekleyen bilet silinirken hata: $e');
    }
  }

  // SuperAdmin: tüm firmaların biletleri (service_role key ile çağrılmalı)
  Future<Map<String, dynamic>> getGlobalStats() async {
    try {
      final total = await _client
          .from('dt_tickets')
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

