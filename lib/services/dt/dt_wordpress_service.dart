import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

class DtWordPressService {
  final _logger = Logger();
  
  // WordPress veya WooCommerce bilgileri
  final String _baseUrl = 'https://drugayaturtsiya.com';
  final String _username = 'info@drugayaturtsiya.com';
  final String _appPassword = 'UlcO 7kCS E8dW 2gh0 xwsa niZf';

  /// Basic Auth için yetkilendirme başlığı (Authorization header) oluşturur.
  String get _basicAuthHeader {
    final credentials = '$_username:$_appPassword';
    final base64Credentials = base64Encode(utf8.encode(credentials));
    return 'Basic $base64Credentials';
  }

  /// WooCommerce üzerinden son siparişleri (bilet/rezervasyonları) çeker.
  Future<List<dynamic>> fetchOrders() async {
    try {
      final targetUrl = '$_baseUrl/wp-json/wc/v3/orders?per_page=20';
      final proxyUrl = 'https://api.codetabs.com/v1/proxy?quest=' + Uri.encodeComponent(targetUrl);
      
      final response = await http.get(
        Uri.parse(proxyUrl),
        headers: {
          'Authorization': _basicAuthHeader,
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _logger.i('WordPress üzerinden ${data.length} sipariş çekildi.');
        return data;
      } else {
        _logger.e('WordPress API Hatası: ${response.statusCode} - ${response.body}');
        throw Exception('WordPress üzerinden veriler alınamadı. Kod: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('WordPress Bağlantı Hatası: $e');
      rethrow;
    }
  }

  /// Belirli bir order id'sini getirir
  Future<Map<String, dynamic>> fetchOrderById(int id) async {
    try {
      final uri = Uri.parse('$_baseUrl/wp-json/wc/v3/orders/$id');
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': _basicAuthHeader,
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data;
      } else {
        _logger.e('WordPress API Hatası: ${response.statusCode}');
        throw Exception('WordPress sipariş alınamadı.');
      }
    } catch (e) {
      _logger.e('WordPress Bağlantı Hatası: $e');
      rethrow;
    }
  }
}
