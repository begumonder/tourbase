import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/app_config.dart';
import '../../models/ticket_model.dart';
import '../../services/pdf_services.dart';

enum _TicketStyle { normal, pioneer }

/// Önce bilet türü seçtirir, sonra önizleme dialogunu açar.
void showTicketTypeSelectionDialog(BuildContext context, Ticket ticket) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(children: [
        Icon(Icons.confirmation_number, color: AppConfig.primaryGreen),
        SizedBox(width: 8),
        Text('Bilet Türü Seçin'),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _typeOption(
            icon: Icons.local_activity,
            color: const Color(0xFF1A6B35),
            title: 'Pioneer Travel',
            subtitle: 'Pioneer Travel tasarımlı bilet',
            onTap: () {
              Navigator.pop(ctx);
              showDialog(
                context: context,
                builder: (_) => _TicketPreviewDialog(
                    ticket: ticket, style: _TicketStyle.pioneer),
              );
            },
          ),
          const SizedBox(height: 10),
          _typeOption(
            icon: Icons.receipt_long,
            color: AppConfig.primaryGreen,
            title: 'Normal Bilet',
            subtitle: 'Standart tasarımlı bilet',
            onTap: () {
              Navigator.pop(ctx);
              showDialog(
                context: context,
                builder: (_) => _TicketPreviewDialog(
                    ticket: ticket, style: _TicketStyle.normal),
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal')),
      ],
    ),
  );
}

Widget _typeOption({
  required IconData icon,
  required Color color,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(12),
        color: color.withValues(alpha: 0.05),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text(subtitle,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ]),
        ),
        Icon(Icons.arrow_forward_ios, color: color, size: 15),
      ]),
    ),
  );
}

/// Geriye dönük uyumluluk için normal bilet önizlemesi.
void showTicketPreviewDialog(BuildContext context, Ticket ticket) {
  showDialog(
    context: context,
    builder: (ctx) =>
        _TicketPreviewDialog(ticket: ticket, style: _TicketStyle.normal),
  );
}

/// isPioneer flag'e göre doğrudan önizleme dialogunu açar.
void showTicketPreviewDialogByStyle(BuildContext context, Ticket ticket,
    {bool isPioneer = false}) {
  showDialog(
    context: context,
    builder: (_) => _TicketPreviewDialog(
      ticket: ticket,
      style: isPioneer ? _TicketStyle.pioneer : _TicketStyle.normal,
    ),
  );
}

class _TicketPreviewDialog extends StatefulWidget {
  final Ticket ticket;
  final _TicketStyle style;
  const _TicketPreviewDialog(
      {required this.ticket, this.style = _TicketStyle.normal});

  @override
  State<_TicketPreviewDialog> createState() => _TicketPreviewDialogState();
}

class _TicketPreviewDialogState extends State<_TicketPreviewDialog> {
  late Future<Uint8List> _imageFuture;
  final _pdf = PdfService();

  @override
  void initState() {
    super.initState();
    _imageFuture = widget.style == _TicketStyle.pioneer
        ? _pdf.generatePioneerTicketImage(widget.ticket)
        : _pdf.generateTicketImage(widget.ticket);
  }

  String get _title => widget.style == _TicketStyle.pioneer
      ? 'Pioneer Bilet #${widget.ticket.ticketNo}'
      : 'Bilet #${widget.ticket.ticketNo}';

  String get _filename => widget.style == _TicketStyle.pioneer
      ? 'pioneer_bilet_${widget.ticket.ticketNo}'
      : 'bilet_${widget.ticket.ticketNo}';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Başlık
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Icon(Icons.confirmation_number,
                    color: widget.style == _TicketStyle.pioneer
                        ? const Color(0xFF1A6B35)
                        : AppConfig.primaryGreen,
                    size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ]),
            ),
            const Divider(height: 1),

            Flexible(
              child: FutureBuilder<Uint8List>(
                future: _imageFuture,
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Bilet oluşturuluyor...',
                            style: TextStyle(color: Colors.grey)),
                      ]),
                    );
                  }
                  if (snap.hasError || !snap.hasData) {
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'Görüntü oluşturulamadı\n${snap.error ?? ''}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        TextButton.icon(
                          onPressed: () => setState(() {
                            _imageFuture =
                                widget.style == _TicketStyle.pioneer
                                    ? _pdf.generatePioneerTicketImage(
                                        widget.ticket)
                                    : _pdf.generateTicketImage(widget.ticket);
                          }),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tekrar Dene'),
                        ),
                      ]),
                    );
                  }

                  final imageBytes = snap.data!;
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(imageBytes, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await _pdf.sharePdf(imageBytes, _filename,
                                  ext: 'jpg');
                            },
                            icon: const Icon(Icons.download, size: 18),
                            label: const Text('İndir'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  widget.style == _TicketStyle.pioneer
                                      ? const Color(0xFF1A6B35)
                                      : AppConfig.primaryGreen,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                final xFile = XFile.fromData(imageBytes,
                                    name: '$_filename.jpg',
                                    mimeType: 'image/jpeg');
                                await Share.shareXFiles([xFile],
                                    text: _title);
                              } catch (_) {
                                await _pdf.sharePdf(imageBytes, _filename,
                                    ext: 'jpg');
                              }
                            },
                            icon: const Icon(Icons.share, size: 18),
                            label: const Text('Paylaş',
                                style:
                                    TextStyle(fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  widget.style == _TicketStyle.pioneer
                                      ? const Color(0xFF1A6B35)
                                      : AppConfig.primaryGreen,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
