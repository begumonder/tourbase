import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

class GroqAIService {
  final String apiKey;
  final logger = Logger();
  late final Dio dio;

  GroqAIService({required this.apiKey}) {
    dio = Dio(BaseOptions(
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));
  }

  // Clipboarddan bilet verisi ayıkla (AI ile)
  Future<Map<String, String>> parseTicketFromClipboard(String clipboardText) async {
    try {
      logger.i('AI ile bilet analizi başlatılıyor...');

      final prompt = '''
Aşağıdaki rezervasyon metnini analiz et ve SADECE şu JSON formatında cevap ver, başka hiçbir şey yazma:

{
  "musteri_adi": "Müşteri adı soyadı (telefon numarası olmadan)",
  "telefon": "Telefon numarası",
  "tur": "Tur adı",
  "otel": "Otel adı (Kendi Gelecek yazıyorsa aynen 'Kendi Gelecek' yaz)",
  "tarih": "GG.AA.YYYY formatında sadece tarih",
  "pickup": "Alınış saati (sadece saat, örn: 10:00)",
  "pax": "Yetişkin-Çocuk-Bebek formatında",
  "balance": "Kalan ödeme miktarı (sadece sayı)"
}

Metin:
$clipboardText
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

      final content = response.data['choices'][0]['message']['content'].toString().trim();
      logger.i('AI cevabı alındı');

      // JSON'u çıkar
      String jsonStr = content;
      if (content.contains('{')) {
        jsonStr = content.substring(content.indexOf('{'), content.lastIndexOf('}') + 1);
      }

      final Map<String, dynamic> decoded = jsonDecode(jsonStr);
      final result = decoded.map((key, value) => MapEntry(key, value.toString()));
      
      return result;

    } catch (e) {
      logger.e('AI analiz hatası: $e');
      if (e is DioException) {
        logger.e('Dio Hata Detayı: ${e.response?.data}');
      }
      throw Exception('Analiz hatası: $e');
    }
  }
}