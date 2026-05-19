import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:excel/excel.dart' as xl;
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/ticket_model.dart';
import 'web_download.dart';

class PdfService {
  static const _primaryGreen = PdfColor.fromInt(0xFF286D4A);
  static const _accentOrange = PdfColor.fromInt(0xFFF09C3E);
  static const _bgLightGrey = PdfColor.fromInt(0xFFF5F6F8);
  static const _textRed = PdfColor.fromInt(0xFFE53935);

  // Pioneer brand colors
  static const _pGreen = PdfColor.fromInt(0xFF1A6B35);
  static const _pOrange = PdfColor.fromInt(0xFFF5921E);
  static const _pLightGreen = PdfColor.fromInt(0xFFE9F5EE);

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
    final pdf = pw.Document(theme: theme);

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(1400, 800, marginAll: 0),
        build: (context) => _buildExactTicketPage(ticket),
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> generateTicketImage(Ticket ticket) async {
    final pdfBytes = await generateTicketPdf(ticket);
    await for (final page in Printing.raster(pdfBytes, dpi: 150)) {
      return await page.toPng();
    }
    throw Exception('Bilet görüntüsü oluşturulamadı');
  }

  // ── Pioneer Travel ticket ────────────────────────────────────────

  Future<Uint8List> _loadAssetBytes(String path) async {
    final data = await rootBundle.load(path);
    return data.buffer.asUint8List();
  }

  Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  // Rasterize edilmiş ticket PNG'si üzerine logoları dart:ui canvas ile çizer.
  // PNG embed → freeze sorununu bu şekilde bypass ediyoruz.
  Future<Uint8List> _compositeLogos(
      Uint8List ticketPng, Uint8List pioneerBytes, Uint8List tursabBytes) async {
    final ticketImg = await _decodeImage(ticketPng);
    final pioneerImg = await _decodeImage(pioneerBytes);
    final tursabImg = await _decodeImage(tursabBytes);

    final w = ticketImg.width.toDouble();
    final h = ticketImg.height.toDouble();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, w, h));
    final paint = ui.Paint();

    canvas.drawImage(ticketImg, ui.Offset.zero, paint);

    // Pioneer logo: PDF pt (48, 28), boyut (360 × 64)
    canvas.drawImageRect(
      pioneerImg,
      ui.Rect.fromLTWH(0, 0, pioneerImg.width.toDouble(), pioneerImg.height.toDouble()),
      const ui.Rect.fromLTWH(48 * 150.0 / 72.0, 28 * 150.0 / 72.0, 360 * 150.0 / 72.0, 64 * 150.0 / 72.0),
      paint,
    );

    // TÜRSAB logo: PDF pt (1268, 690), kare 100 × 100
    canvas.drawImageRect(
      tursabImg,
      ui.Rect.fromLTWH(0, 0, tursabImg.width.toDouble(), tursabImg.height.toDouble()),
      const ui.Rect.fromLTWH(1268 * 150.0 / 72.0, 690 * 150.0 / 72.0, 100 * 150.0 / 72.0, 100 * 150.0 / 72.0),
      paint,
    );

    // Alan ikonları: PDF pt → piksel (150dpi, scale=150/72)
    // _pField height=100, daire 46×46 → merkez: (x+23, y+50)
    // _pBalanceField: padding h=16,v=12, iç yükseklik=84 → daire merkez: (x+16+23, y+12+19+23)
    const s = 150.0 / 72.0;
    const iconColor = ui.Color(0xFF1A6B35);
    const iconSize = 54.0;

    final fieldIcons = <(double, double, int)>[
      (73.0, 225.0, Icons.directions_bus.codePoint),
      (743.0, 225.0, Icons.person.codePoint),
      (73.0, 355.0, Icons.hotel.codePoint),
      (743.0, 355.0, Icons.group.codePoint),
      (73.0, 485.0, Icons.access_time.codePoint),
      (743.0, 485.0, Icons.calendar_today.codePoint),
      (73.0, 605.0, Icons.phone.codePoint),
      (759.0, 597.0, Icons.attach_money.codePoint),
    ];

    for (final (cxPt, cyPt, cp) in fieldIcons) {
      _drawMaterialIcon(canvas, cp, cxPt * s, cyPt * s, iconSize, iconColor);
    }

    final picture = recorder.endRecording();
    final finalImg = await picture.toImage(ticketImg.width, ticketImg.height);
    final data = await finalImg.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw Exception('Logo kompozisyonu basarisiz');
    return data.buffer.asUint8List();
  }

  void _drawMaterialIcon(ui.Canvas canvas, int codepoint, double cx, double cy,
      double size, ui.Color color) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      fontFamily: 'MaterialIcons',
      fontSize: size,
    ))
      ..pushStyle(ui.TextStyle(
        color: color,
        fontFamily: 'MaterialIcons',
        fontSize: size,
      ))
      ..addText(String.fromCharCode(codepoint));

    final para = builder.build();
    para.layout(ui.ParagraphConstraints(width: size * 2));
    canvas.drawParagraph(
      para,
      ui.Offset(cx - para.longestLine / 2, cy - para.height / 2),
    );
  }

  Future<Uint8List> generatePioneerTicketImage(Ticket ticket) async {
    final theme = await _getTheme();

    // 1. Vector-only PDF (PNG embed yok → donma yok)
    final pdf = pw.Document(theme: theme);
    pdf.addPage(pw.Page(
      pageFormat: const PdfPageFormat(1400, 800, marginAll: 0),
      build: (_) => _buildPioneerPage(ticket),
    ));
    final pdfBytes = await pdf.save();

    // 2. PDF → PNG rasterize
    late Uint8List ticketPng;
    await for (final page in Printing.raster(pdfBytes, dpi: 150)) {
      ticketPng = await page.toPng();
      break;
    }

    // 3. Logoları dart:ui canvas ile üstüne çiz
    final pioneerLogo = await _loadAssetBytes('assets/logos/pioneer_logo.png');
    final tursabLogo  = await _loadAssetBytes('assets/logos/tursab_logo.png');
    return _compositeLogos(ticketPng, pioneerLogo, tursabLogo);
  }

  pw.Widget _buildPioneerPage(Ticket ticket) {
    return pw.Container(
      width: 1400,
      height: 800,
      color: PdfColors.white,
      child: pw.Stack(children: [
        // ── Arka plan wave desen (sağ üst) ─────────────────────────
        pw.Positioned(
          left: 580, top: 0,
          child: pw.CustomPaint(
            size: const PdfPoint(820, 230),
            painter: (g, s) {
              // Açık turuncu/krem dolgu
              g.setFillColor(const PdfColor(1.0, 0.94, 0.87));
              g.moveTo(s.x * 0.18, 0);
              g.lineTo(s.x, 0);
              g.lineTo(s.x, s.y);
              g.curveTo(s.x * 0.7, s.y * 0.85, s.x * 0.45, s.y * 0.65, s.x * 0.18, 0);
              g.fillPath();
              // Turuncu üst şerit
              g.setFillColor(_pOrange);
              g.moveTo(s.x * 0.35, 0);
              g.lineTo(s.x, 0);
              g.lineTo(s.x, s.y * 0.38);
              g.curveTo(s.x * 0.78, s.y * 0.28, s.x * 0.58, s.y * 0.15, s.x * 0.35, 0);
              g.fillPath();
              // Yeşil şerit
              g.setFillColor(_pGreen);
              g.moveTo(s.x * 0.48, 0);
              g.lineTo(s.x, 0);
              g.lineTo(s.x, s.y * 0.18);
              g.curveTo(s.x * 0.82, s.y * 0.13, s.x * 0.65, s.y * 0.07, s.x * 0.48, 0);
              g.fillPath();
            },
          ),
        ),

        // ── RESERVATION TICKET ──────────────────────────────────────
        pw.Positioned(
          left: 50, top: 112,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('RESERVATION TICKET',
                  style: pw.TextStyle(
                      color: PdfColors.grey800,
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 6),
              pw.Container(width: 228, height: 3, color: _pOrange),
            ],
          ),
        ),

        // ── Alan satırları (4 × 2) ──────────────────────────────────
        _pField(50, 175, 620, 'EXCURSION', ticket.tourType),
        _pField(720, 175, 620, 'NAME', ticket.customerName),

        _pField(50, 305, 620, 'HOTEL / ROOM', ticket.hotel),
        _pField(720, 305, 620, 'PAX', ticket.pax),

        _pField(50, 435, 620, 'PICK-UP (Time / Place)', ticket.pickupPlace),
        _pField(720, 435, 620, 'DATE', ticket.date),

        _pField(50, 555, 620, 'PHONE', ticket.phone),
        _pBalanceField(720, 543, 620, ticket.balanceFormatted),

        // ── Alt çizgi ──────────────────────────────────────────────
        pw.Positioned(
          left: 50, top: 692,
          child: pw.Container(width: 1300, height: 1, color: PdfColors.grey300),
        ),

        // ── Alt bilgi yazısı ───────────────────────────────────────
        pw.Positioned(
          left: 50, top: 710,
          child: pw.Text(
            'Bu bilet takip amaclidir, mali yukumlulugu yoktur / For tracking purposes only, no financial liability',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey500),
          ),
        ),

      ]),
    );
  }

  pw.Widget _pField(double x, double y, double w, String label, String value) {
    return pw.Positioned(
      left: x,
      top: y,
      child: pw.SizedBox(
        width: w,
        height: 100,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            // Yuvarlak ikon göstergesi
            pw.Container(
              width: 46, height: 46,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: _pLightGreen,
                border: pw.Border.all(color: _pGreen, width: 1),
              ),
            ),
            pw.SizedBox(width: 14),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(label,
                    style: pw.TextStyle(
                        color: _pGreen,
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                pw.Text(value,
                    style: const pw.TextStyle(
                        fontSize: 18, color: PdfColors.grey800)),
                pw.SizedBox(height: 6),
                pw.Container(width: w - 70, height: 2, color: _pGreen),
              ],
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _pBalanceField(double x, double y, double w, String value) {
    return pw.Positioned(
      left: x,
      top: y,
      child: pw.Container(
        width: w,
        height: 108,
        padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: pw.BoxDecoration(
            color: _pLightGreen,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: _pGreen, width: 1)),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(
              width: 46, height: 46,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: PdfColors.white,
                border: pw.Border.all(color: _pGreen, width: 1),
              ),
            ),
            pw.SizedBox(width: 14),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('BALANCE',
                    style: pw.TextStyle(
                        color: _pGreen,
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                pw.Text(value,
                    style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: _pGreen)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────

  Future<Uint8List> generateExcel(List<Ticket> tickets) async {
    final excel = xl.Excel.createExcel();
    final sheet = excel['Sheet1'];

    final headers = [
      'No', 'Müşteri Adı', 'Tur / Aktivite', 'Otel / Oda',
      'Tarih', 'PAX', 'Balance', 'Para Birimi', 'Notlar',
    ];

    for (var i = 0; i < headers.length; i++) {
      sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .value = headers[i];
    }

    for (var r = 0; r < tickets.length; r++) {
      final t = tickets[r];
      final row = [
        t.ticketNo, t.customerName, t.tourType, t.hotel,
        t.date, t.pax, t.balance.toStringAsFixed(2), t.currency, t.notes,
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

  pw.Widget _buildExactTicketPage(Ticket ticket) {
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
              color: _primaryGreen,
              padding: const pw.EdgeInsets.symmetric(horizontal: 50),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text('Reservation',
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 48,
                          fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(width: 60),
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
          _buildPosBox(50, 180, 670, 'EXCURSION', ticket.tourType, 200),
          _buildPosBox(750, 180, 600, 'NAME', ticket.customerName, 150),

          // Row 2: HOTEL/ROOM | PAX
          _buildPosBox(50, 300, 900, 'HOTEL/ROOM', ticket.hotel, 200),
          _buildPosBox(980, 300, 370, 'PAX', ticket.pax, 100),

          // Row 3: PICK-UP PLACE | DATE
          _buildPosBox(50, 420, 900, 'PICK-UP PLACE', ticket.pickupPlace, 200),
          _buildPosBox(980, 420, 370, 'DATE', ticket.date, 100),

          // Row 4: PHONE | BALANCE
          _buildPosBox(50, 540, 670, 'PHONE', ticket.phone, 150),
          _buildPosBox(750, 540, 600, 'BALANCE', ticket.balanceFormatted, 150),

          // Footer bar
          pw.Positioned(
            left: 0,
            top: 680,
            child: pw.Container(width: 1400, height: 120, color: _primaryGreen),
          ),

          // Footer text
          pw.Positioned(
            left: 0,
            top: 725,
            child: pw.Container(
              width: 1150,
              alignment: pw.Alignment.center,
              child: pw.Text(
                'Bu bilet takip amaçlıdır, mali yükümlülüğü yoktur / For tracking purposes only, no financial liability',
                style: const pw.TextStyle(color: PdfColors.white, fontSize: 14),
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
                      fontSize: 18,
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
        border:
            pw.Border(bottom: pw.BorderSide(color: _primaryGreen, width: 2)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('TourBase — Mutabakat Raporu',
                  style: pw.TextStyle(
                      color: _primaryGreen,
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
                  color: _primaryGreen)),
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
          decoration: const pw.BoxDecoration(color: _primaryGreen),
          children: ['No', 'Müşteri', 'Tur', 'Otel', 'Tarih', 'Balance', 'Notlar']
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
                      child:
                          pw.Text(cell, style: const pw.TextStyle(fontSize: 9)),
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
              color: _primaryGreen,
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
    try {
      downloadWeb(bytes, filename, ext);
    } catch (_) {
      await Printing.sharePdf(bytes: bytes, filename: '$filename.$ext');
    }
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
            border: pw.Border(
                bottom: pw.BorderSide(color: _primaryGreen, width: 2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('TourBase — Tur Manifestosu',
                      style: pw.TextStyle(
                          color: _primaryGreen,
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
            border:
                pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                  'Sayfa ${context.pageNumber} / ${context.pagesCount}',
                  style: const pw.TextStyle(
                      fontSize: 9, color: PdfColors.grey)),
              pw.Text(
                  'Toplam: $totalAdult Yetişkin, $totalChild Çocuk, $totalBaby Bebek  |  ${tickets.length} Müşteri',
                  style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: _primaryGreen)),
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
                  child: pw.Text('🚐 Şoför: $driverName',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Expanded(
                  child: pw.Text('🗣️ Rehber: $guideName',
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
                decoration: const pw.BoxDecoration(color: _primaryGreen),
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
                      color:
                          i.isEven ? PdfColors.white : _bgLightGrey),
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
                                style:
                                    const pw.TextStyle(fontSize: 9)),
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
