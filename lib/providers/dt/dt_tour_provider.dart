import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/tour_model.dart';

class DtTourProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;
  final _logger = Logger();

  List<Tour> _tours = [];
  bool _isLoading = false;

  List<Tour> get tours => _tours;
  bool get isLoading => _isLoading;

  Future<void> fetchTours() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _client
          .from('dt_tours')
          .select()
          .order('created_at', ascending: false);
      _tours = (response as List)
          .map((e) => Tour.fromJson(e as Map<String, dynamic>))
          .toList();
      _logger.i('${_tours.length} tur yüklendi');
    } catch (e) {
      _logger.e('Tur yükleme: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Tour> addTour(Tour tour) async {
    try {
      final response = await _client
          .from('dt_tours')
          .insert(tour.toJson())
          .select()
          .single();
      final newTour = Tour.fromJson(response);
      _tours.insert(0, newTour);
      notifyListeners();
      return newTour;
    } catch (e) {
      _logger.e('Tur ekleme: $e');
      rethrow;
    }
  }

  Future<void> updateTour(Tour tour) async {
    try {
      final intId = int.tryParse(tour.id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('dt_tours').update(tour.toJson()).eq('id', intId);
      final idx = _tours.indexWhere((t) => t.id == tour.id);
      if (idx != -1) {
        _tours[idx] = tour;
        notifyListeners();
      }
    } catch (e) {
      _logger.e('Tur güncelleme: $e');
      rethrow;
    }
  }

  Future<void> deleteTour(dynamic id) async {
    try {
      final intId = int.tryParse(id.toString());
      if (intId == null) throw Exception('Geçersiz ID');
      await _client.from('dt_tours').delete().eq('id', intId);
      _tours.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      _logger.e('Tur silme: $e');
      rethrow;
    }
  }
}


