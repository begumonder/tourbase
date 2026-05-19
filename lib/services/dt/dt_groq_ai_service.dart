import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

/// Drugaya Turtsiya firmasına özel AI parse servisi.
/// TourBase (birinci firma) ile tamamen bağımsızdır.
class DtGroqAIService {
  final String apiKey;
  final logger = Logger();
  late final Dio dio;

  DtGroqAIService({required this.apiKey}) {
    dio = Dio(BaseOptions(
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ));
  }

  /// DT rezervasyon mesajını parse eder.
  /// Tipik format:
  /// ad soyad | otel | pax | tur | saat | toplam | telefon | kanal | ön ödeme | kalan
  /// Örn: Oxana Shpironok  Meri hotel oludeniz 3*  2  White yacht  16:00  140.00$  79245674641  Tg  0  140.00$
  Future<Map<String, String>> parseTicketFromMessage(String messageText) async {
    try {
      logger.i('[DT] AI rezervasyon analizi başlatılıyor...');

      final prompt = '''
Aşağıdaki rezervasyon metnini analiz et ve SADECE şu JSON formatında cevap ver, başka hiçbir şey yazma:

{
  "musteri_adi": "Müşteri adı soyadı (telefon numarası olmadan)",
  "telefon": "Telefon numarası",
  "tur": "Tur adı",
  "otel": "Otel adı",
  "tarih": "GG.AA.YYYY formatında tarih (yoksa boş bırak)",
  "pickup": "Alınış saati (sadece saat, örn: 16:00)",
  "pax": "Kişi sayısı (sadece rakam)",
  "total": "Toplam ücret (sadece rakam, para birimi sembolü olmadan)",
  "deposit": "Ön ödeme / depozito (sadece rakam, yoksa 0)",
  "balance": "Kalan ödeme = total - deposit (sadece rakam)",
  "currency": "Para birimi: USD, EUR veya TRY"
}

Rezervasyon metnindeki tipik kolon sırası:
ad soyad | otel | pax | tur | saat | toplam fiyat | telefon | kanal | ön ödeme | kalan ödeme

Örnek metin:
Oxana Shpironok  Meri hotel oludeniz 3*  2  White yacht sunset  16:00  140.00\$  79245674641  Tg  0  140.00\$

Bu örnekte:
- musteri_adi = "Oxana Shpironok"
- otel = "Meri hotel oludeniz 3*"
- pax = "2"
- tur = "White yacht sunset"
- pickup = "16:00"
- total = "140"
- telefon = "79245674641"
- deposit = "0"
- balance = "140"
- currency = "USD"

Şimdi analiz edilecek metin:
$messageText
''';

      final response = await dio.post(
        'https://api.groq.com/openai/v1/chat/completions',
        data: {
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {'role': 'user', 'content': prompt}
          ],
        },
      );

      final content =
          response.data['choices'][0]['message']['content'].toString().trim();
      logger.i('[DT] AI cevabı alındı');

      // JSON bloğunu çıkar
      String jsonStr = content;
      if (content.contains('{')) {
        jsonStr = content.substring(
            content.indexOf('{'), content.lastIndexOf('}') + 1);
      }

      final Map<String, dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      logger.e('[DT] AI analiz hatası: $e');
      if (e is DioException) {
        logger.e('[DT] Dio Hata Detayı: ${e.response?.data}');
      }
      throw Exception('DT AI analiz hatası: $e');
    }
  }
}
