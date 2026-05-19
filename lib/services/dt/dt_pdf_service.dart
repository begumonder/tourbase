import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../models/ticket_model.dart';
import '../web_download.dart';

class DtPdfService {
  static const _primaryBlue = PdfColor.fromInt(0xFF00A3E0); // Blue for DT
  static const _accentOrange = PdfColor.fromInt(0xFF607D8B); // Grey for DT
  static const _bgLightGrey = PdfColor.fromInt(0xFFF2F4F8); // Light Grey
  static const _textRed = PdfColor.fromInt(0xFFE53935);

  Future<pw.Font> _loadFont(String path) async {
    final fontData = await rootBundle.load(path);
    return pw.Font.ttf(fontData);
  }

  Future<pw.ThemeData> _getTheme() async {
    final regular = await _loadFont('assets/fonts/Inter_18pt-Regular.ttf');
    final bold = await _loadFont('assets/fonts/Inter_18pt-Bold.ttf');
    return pw.ThemeData.withFont(base: regular, bold: bold);
  }

  Future<Uint8List> generateTicketPdf(Ticket ticket) async {
    final theme = await _getTheme();
    final logoData = await rootBundle.load('assets/images/dt_logo.png');
    final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    final pdf = pw.Document(theme: theme);

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(1400, 800, marginAll: 0),
        build: (context) => _buildExactTicketPage(ticket, logoImage),
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> generateTicketImage(Ticket ticket) async {
    final pdfBytes = await generateTicketPdf(ticket);
    // iOS Safari uyumlu düşük DPI
    await for (final page in Printing.raster(pdfBytes, dpi: 150)) {
      return await page.toPng();
    }
    throw Exception('Bilet görüntüsü oluşturulamadı');
  }

  Future<Uint8List> generateExcel(List<Ticket> tickets) async {
    final excel = xl.Excel.createExcel();
    final sheet = excel['Sheet1'];

    final headers = [
      'No', 'Müşteri Adı', 'Tur / Aktivite', 'Otel / Oda',
      'Tarih', 'PAX', 'Total', 'Deposit', 'Balance', 'Para Birimi', 'Notlar',
    ];
    for (var i = 0; i < headers.length; i++) {
      sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .value = headers[i];
    }

    for (var r = 0; r < tickets.length; r++) {
      final t = tickets[r];
      final row = [
        t.ticketNo, t.customerName, t.tourType, t.hotel, t.date, t.pax,
        t.total.toStringAsFixed(2), t.deposit.toStringAsFixed(2),
        t.balance.toStringAsFixed(2), t.currency, t.notes,
      ];
      for (var c = 0; c < row.length; c++) {
        sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r + 1))
            .value = row[c].toString();
      }
    }

    final bytes = excel.encode();
    if (bytes == null) throw Exception('Excel dosyası oluşturulamadı');
    return Uint8List.fromList(bytes);
  }

  /// Çoklu bilet PDF (mutabakat raporu)
  Future<Uint8List> generateReconciliationPdf(
    List<Ticket> tickets, {
    String? agencyName,
  }) async {
    final theme = await _getTheme();
    final pdf = pw.Document(theme: theme);
    final now = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());

    // Dövize göre toplamlar
    final Map<String, double> totals = {};
    for (final t in tickets) {
      totals[t.currency] = (totals[t.currency] ?? 0) + t.balance;
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildReportHeader(now, agencyName: agencyName),
        footer: (context) => _buildReportFooter(context, totals),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildTicketTable(tickets),
          pw.SizedBox(height: 24),
          _buildTotalRows(totals),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildExactTicketPage(Ticket ticket, pw.MemoryImage logoImage) {
    return pw.Container(
      width: 1400,
      height: 800,
      color: _bgLightGrey,
      child: pw.Stack(
        children: [
          // Header bar
          pw.Positioned(
            left: 0,
            top: 0,
            child: pw.Container(
              width: 1400,
              height: 120,
              color: _primaryBlue,
              padding: const pw.EdgeInsets.symmetric(horizontal: 50),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Image(logoImage, width: 80, height: 80),
                  pw.SizedBox(width: 20),
                  pw.Text('Reservation',
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 48,
                          fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(width: 8),
                  pw.Text('Ticket',
                      style: pw.TextStyle(
                          color: _accentOrange,
                          fontSize: 48,
                          fontWeight: pw.FontWeight.bold)),
                  pw.Spacer(),
                  pw.Text('No ${ticket.ticketNo}',
                      style: pw.TextStyle(
                          color: _textRed,
                          fontSize: 28,
                          fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
          ),

          // Row 1: EXCURSION | NAME
          _buildPosBox(50, 160, 670, 'EXCURSION', ticket.tourType, 200),
          _buildPosBox(750, 160, 600, 'NAME', ticket.customerName, 150),

          // Row 2: HOTEL/ROOM | PAX
          _buildPosBox(50, 260, 900, 'HOTEL/ROOM', ticket.hotel, 200),
          _buildPosBox(980, 260, 370, 'PAX', ticket.pax, 100),

          // Row 3: PICK-UP PLACE | DATE
          _buildPosBox(50, 360, 900, 'PICK-UP TİME', ticket.pickupPlace, 200),
          _buildPosBox(980, 360, 370, 'DATE', ticket.date, 100),

          // Row 4: PHONE | BALANCE
          _buildPosBox(50, 460, 670, 'PHONE', ticket.phone, 150),
          _buildPosBox(750, 460, 600, 'BALANCE', ticket.balanceFormatted, 150),

          // Row 5: EXTRA INFO (notes)
          if (ticket.notes.isNotEmpty)
            _buildPosBox(50, 560, 1300, 'EXTRA INFO', ticket.notes, 200),

          // Footer bar
          pw.Positioned(
            left: 0,
            top: 680,
            child: pw.Container(width: 1400, height: 120, color: _primaryBlue),
          ),

          // Footer text container
          pw.Positioned(
            left: 0,
            top: 725,
            child: pw.Container(
              width: 1150,
              alignment: pw.Alignment.center,
              child: pw.Text(
                'Bu bilet takip amaçlıdır, mali değeri yoktur / For tracking purposes only, no financial liability',
                style: pw.TextStyle(color: PdfColors.white, fontSize: 20),
              ),
            ),
          ),

          // Orange triangle (bottom-right)
          pw.Positioned(
            left: 1200,
            top: 600,
            child: pw.CustomPaint(
              size: const PdfPoint(200, 200),
              painter: (PdfGraphics g, PdfPoint size) {
                g.setFillColor(_accentOrange);
                g.moveTo(0, 0);
                g.lineTo(size.x, 0);
                g.lineTo(size.x, size.y);
                g.fillPath();
              },
            ),
          ),

          // Triangle text: "Reservation"
          pw.Positioned(
            left: 1280,
            top: 730,
            child: pw.Text('Reservation',
                style:
                    const pw.TextStyle(color: PdfColors.white, fontSize: 14)),
          ),
          // Triangle text: "Ticket"
          pw.Positioned(
            left: 1310,
            top: 755,
            child: pw.Text('Ticket',
                style:
                    const pw.TextStyle(color: PdfColors.white, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPosBox(double x, double y, double width, String label,
      String value, double labelW) {
    return pw.Positioned(
      left: x,
      top: y,
      child: pw.Container(
        width: width,
        height: 70,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              width: labelW,
              alignment: pw.Alignment.centerLeft,
              padding: const pw.EdgeInsets.symmetric(horizontal: 16),
              decoration: pw.BoxDecoration(
                  color: _accentOrange,
                  borderRadius: pw.BorderRadius.circular(8)),
              child: pw.Text(label,
                  style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.centerLeft,
                padding: const pw.EdgeInsets.symmetric(horizontal: 16),
                decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: PdfColors.grey300)),
                child: pw.Text(value.toUpperCase(),
                    style: pw.TextStyle(
                        fontSize: 22, fontWeight: pw.FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildReportHeader(String date, {String? agencyName}) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 16),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _primaryBlue, width: 2)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('TourBase – Mutabakat Raporu',
                  style: pw.TextStyle(
                      color: _primaryBlue,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold)),
              pw.Text(date,
                  style: const pw.TextStyle(
                      fontSize: 10, color: PdfColors.grey600)),
            ],
          ),
          if (agencyName != null) ...[
            pw.SizedBox(height: 4),
            pw.Text('Firma: $agencyName',
                style: pw.TextStyle(
                    color: _accentOrange,
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold)),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildReportFooter(pw.Context context, Map<String, double> totals) {
    final totalsText = totals.entries
        .map((e) => '${e.value.toStringAsFixed(2)} ${_currencySymbol(e.key)}')
        .join('  |  ');
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Sayfa ${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
          pw.Text('Toplam: $totalsText',
              style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _primaryBlue)),
        ],
      ),
    );
  }

  pw.Widget _buildTicketTable(List<Ticket> tickets) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FixedColumnWidth(40),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(1.5),
        4: const pw.FixedColumnWidth(65),
        5: const pw.FixedColumnWidth(70),
        6: const pw.FlexColumnWidth(2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _primaryBlue),
          children:
              ['No', 'Müşteri', 'Tur', 'Otel', 'Tarih', 'Balance', 'Notlar']
                  .map((h) => pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(h,
                            style: pw.TextStyle(
                                color: PdfColors.white,
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 10)),
                      ))
                  .toList(),
        ),
        ...tickets.asMap().entries.map((entry) {
          final t = entry.value;
          return pw.TableRow(
            decoration: pw.BoxDecoration(
                color: entry.key.isEven ? PdfColors.white : _bgLightGrey),
            children: [
              t.ticketNo,
              t.customerName,
              t.tourType,
              t.hotel,
              t.date,
              t.balanceFormatted,
              t.notes,
            ]
                .map((cell) => pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(cell.toString(),
                          style: const pw.TextStyle(fontSize: 9)),
                    ))
                .toList(),
          );
        }),
      ],
    );
  }

  pw.Widget _buildTotalRows(Map<String, double> totals) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: totals.entries.map((e) {
        final sym = _currencySymbol(e.key);
        return pw.Container(
          margin: const pw.EdgeInsets.only(left: 8),
          padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: const pw.BoxDecoration(
              color: _primaryBlue,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
          child: pw.Text('TOPLAM ${e.key}: ${e.value.toStringAsFixed(2)} $sym',
              style: pw.TextStyle(
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14)),
        );
      }).toList(),
    );
  }

  String _currencySymbol(String currency) {
    switch (currency) {
      case 'USD':
        return '\$';
      case 'TRY':
        return '₺';
      default:
        return '€';
    }
  }

  Future<void> sharePdf(Uint8List bytes, String filename,
      {String ext = 'pdf'}) async {
    downloadWeb(bytes, filename, ext);
  }

  /// Tur manifesto PDF — rehber ve şoföre verilecek katılımcı listesi
  Future<Uint8List> generateTourManifestPdf({
    required String tourName,
    required String tourDate,
    required String tourLanguage,
    required String driverName,
    required String guideName,
    required List<Ticket> tickets,
    required int totalAdult,
    required int totalChild,
    required int totalBaby,
  }) async {
    final theme = await _getTheme();
    final pdf = pw.Document(theme: theme);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border:
                pw.Border(bottom: pw.BorderSide(color: _primaryBlue, width: 2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('TourBase - Tur Manifestosu',
                      style: pw.TextStyle(
                          color: _primaryBlue,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 4),
                  pw.Text(tourName,
                      style: pw.TextStyle(
                          color: _accentOrange,
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Tarih: $tourDate',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Dil: $tourLanguage',
                      style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Sayfa ${context.pageNumber} / ${context.pagesCount}',
                  style:
                      const pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
              pw.Text(
                  'Toplam: $totalAdult Yetişkin, $totalChild Çocuk, $totalBaby Bebek  |  ${tickets.length} Müşteri',
                  style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: _primaryBlue)),
            ],
          ),
        ),
        build: (context) => [
          // Şoför ve rehber bilgileri
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            margin: const pw.EdgeInsets.only(bottom: 16),
            decoration: pw.BoxDecoration(
              color: _bgLightGrey,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('Şoför: $driverName',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Expanded(
                  child: pw.Text('Rehber: $guideName',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Text(
                    'PAX: $totalAdult+$totalChild+$totalBaby = ${totalAdult + totalChild + totalBaby}',
                    style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: _accentOrange)),
              ],
            ),
          ),

          // Katılımcı tablosu
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FixedColumnWidth(30),
              1: const pw.FlexColumnWidth(2.5),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(1.5),
              4: const pw.FixedColumnWidth(55),
              5: const pw.FlexColumnWidth(1.5),
              6: const pw.FixedColumnWidth(65),
              7: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _primaryBlue),
                children: [
                  '#',
                  'Müşteri',
                  'Otel',
                  'Alınış',
                  'PAX',
                  'Telefon',
                  'Balance',
                  'Notlar'
                ]
                    .map((h) => pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(h,
                              style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 10)),
                        ))
                    .toList(),
              ),
              ...tickets.asMap().entries.map((entry) {
                final i = entry.key;
                final t = entry.value;
                return pw.TableRow(
                  decoration: pw.BoxDecoration(
                      color: i.isEven ? PdfColors.white : _bgLightGrey),
                  children: [
                    '${i + 1}',
                    t.customerName,
                    t.hotel,
                    t.pickupPlace,
                    t.pax,
                    t.phone,
                    t.balanceFormatted,
                    t.notes,
                  ]
                      .map((cell) => pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(cell,
                                style: const pw.TextStyle(fontSize: 9)),
                          ))
                      .toList(),
                );
              }),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }


}
