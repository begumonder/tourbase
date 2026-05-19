import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/app_config.dart';
import '../../models/ticket_model.dart';
import '../../services/dt/dt_pdf_service.dart';

/// Bileti JPG olarak önizleme ve paylaşım dialog'u.
/// Sadece Flutter Web hedefi â€” dart:io, path_provider yok.
void showDtTicketPreviewDialog(BuildContext context, Ticket ticket) {
  showDialog(
    context: context,
    builder: (ctx) => _DtTicketPreviewDialog(ticket: ticket),
  );
}

class _DtTicketPreviewDialog extends StatefulWidget {
  final Ticket ticket;
  const _DtTicketPreviewDialog({required this.ticket});

  @override
  State<_DtTicketPreviewDialog> createState() => _DtTicketPreviewDialogState();
}

class _DtTicketPreviewDialogState extends State<_DtTicketPreviewDialog> {
  late Future<Uint8List> _imageFuture;
  final _pdf = DtPdfService();

  @override
  void initState() {
    super.initState();
    _imageFuture = _pdf.generateTicketImage(widget.ticket);
  }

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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.confirmation_number,
                      color: AppConfig.primaryGreen, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bilet #${widget.ticket.ticketNo}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // İçerik â€” FutureBuilder ile yükleme/hata/önizleme
            Flexible(
              child: FutureBuilder<Uint8List>(
                future: _imageFuture,
                builder: (ctx, snap) {
                  // Yükleniyor
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Bilet oluşturuluyor...',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }

                  // Hata
                  if (snap.hasError || !snap.hasData) {
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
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
                            onPressed: () =>
                                setState(() {
                                  _imageFuture = _pdf.generateTicketImage(widget.ticket);
                                }),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    );
                  }

                  final imageBytes = snap.data!;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Görsel önizleme
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              imageBytes,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 1),

                      // Butonlar
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            // İndir (web download)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  await _pdf.sharePdf(
                                    imageBytes,
                                    'bilet_${widget.ticket.ticketNo}',
                                    ext: 'jpg',
                                  );
                                },
                                icon: const Icon(Icons.download, size: 18),
                                label: const Text('İndir'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppConfig.primaryGreen,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Paylaş (WhatsApp, Telegram vb.)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  try {
                                    final xFile = XFile.fromData(
                                      imageBytes,
                                      name: 'bilet_${widget.ticket.ticketNo}.jpg',
                                      mimeType: 'image/jpeg',
                                    );
                                    await Share.shareXFiles(
                                      [xFile],
                                      text:
                                          'Bilet #${widget.ticket.ticketNo}',
                                    );
                                  } catch (_) {
                                    // Web Share API desteklenmiyor â€” indir
                                    await _pdf.sharePdf(
                                      imageBytes,
                                      'bilet_${widget.ticket.ticketNo}',
                                      ext: 'jpg',
                                    );
                                  }
                                },
                                icon: const Icon(Icons.share, size: 18),
                                label: const Text('Paylaş',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppConfig.primaryGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

