import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/tour_model.dart';
import '../../models/ticket_model.dart';
import '../../providers/dt/dt_tour_provider.dart';
import '../../providers/dt/dt_ticket_provider.dart';
import '../../providers/dt/dt_employee_provider.dart';
import '../../services/dt/dt_pdf_service.dart';

class TourDetailScreen extends StatefulWidget {
  final String tourId;
  const TourDetailScreen({super.key, required this.tourId});

  @override
  State<TourDetailScreen> createState() => _TourDetailScreenState();
}

class _TourDetailScreenState extends State<TourDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DtTicketProvider>().fetchTickets();
      context.read<DtEmployeeProvider>().fetchEmployees();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<DtTourProvider, DtTicketProvider, DtEmployeeProvider>(
      builder: (context, tourProv, ticketProv, empProv, _) {
        final tour = tourProv.tours.where((t) =>
            t.id.toString() == widget.tourId).firstOrNull;

        if (tour == null) {
          return const Center(child: Text('Tur bulunamadı'));
        }

        // Sadece manuel biletlerden eşleşen tur adı ve tarih
        final matchingTickets = ticketProv.manualTickets.where((t) {
          final nameMatch = t.tourType.toLowerCase().trim() ==
              tour.tourName.toLowerCase().trim();
          final dateMatch = t.date.trim() == tour.tourDate.trim();
          return nameMatch && dateMatch;
        }).toList();

        final driver = tour.driverId != null
            ? empProv.employees
                .where((e) => e.id == tour.driverId)
                .firstOrNull
            : null;
        final guide = tour.guideId != null
            ? empProv.employees
                .where((e) => e.id == tour.guideId)
                .firstOrNull
            : null;

        // PAX toplamı
        int totalAdult = 0, totalChild = 0, totalBaby = 0;
        for (final t in matchingTickets) {
          final parts = t.pax.split('-');
          if (parts.isNotEmpty) totalAdult += int.tryParse(parts[0]) ?? 0;
          if (parts.length > 1) totalChild += int.tryParse(parts[1]) ?? 0;
          if (parts.length > 2) totalBaby += int.tryParse(parts[2]) ?? 0;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConfig.paddingLG),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(tour.tourName,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton.icon(
                    onPressed: matchingTickets.isEmpty
                        ? null
                        : () => _downloadTourPdf(
                            tour, matchingTickets, driver, guide,
                            totalAdult, totalChild, totalBaby),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Tur PDF İndir'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppConfig.accentOrange),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Tur bilgileri
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConfig.radiusMD),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _infoTile(Icons.calendar_today, 'Tarih', tour.tourDate),
                          _infoTile(Icons.language, 'Dil', tour.tourLanguage),
                          _infoTile(Icons.drive_eta, 'Åoför',
                              driver?.name ?? 'Atanmadı'),
                          _infoTile(Icons.record_voice_over, 'Rehber',
                              guide?.name ?? 'Atanmadı'),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _statBox('Toplam Müşteri',
                              matchingTickets.length.toString(),
                              AppConfig.dtPrimary),
                          _statBox('Yetişkin', totalAdult.toString(),
                              AppConfig.accentOrange),
                          _statBox('Çocuk', totalChild.toString(),
                              Colors.blue),
                          _statBox('Bebek', totalBaby.toString(),
                              Colors.purple),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Müşteri listesi
              Text(
                'Müşteriler (${matchingTickets.length} kişi)',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              if (matchingTickets.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off,
                              size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            '"${tour.tourName}" adlı ve "${tour.tourDate}" tarihli bilet bulunamadı.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppConfig.textLight),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Scrollbar(
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 20,
                      headingRowColor: WidgetStateProperty.all(
                          AppConfig.dtPrimary.withValues(alpha: 0.08)),
                      columns: const [
                        DataColumn(label: Text('#')),
                        DataColumn(label: Text('Müşteri')),
                        DataColumn(label: Text('Otel')),
                        DataColumn(label: Text('Alınış')),
                        DataColumn(label: Text('PAX')),
                        DataColumn(label: Text('Telefon')),
                        DataColumn(label: Text('Balance')),
                        DataColumn(label: Text('Notlar')),
                      ],
                      rows: matchingTickets.asMap().entries.map((entry) {
                        final i = entry.key;
                        final t = entry.value;
                        return DataRow(cells: [
                          DataCell(Text('${i + 1}')),
                          DataCell(SizedBox(
                            width: 140,
                            child: Text(t.customerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                          )),
                          DataCell(SizedBox(
                              width: 120,
                              child: Text(t.hotel,
                                  overflow: TextOverflow.ellipsis))),
                          DataCell(SizedBox(
                              width: 100,
                              child: Text(t.pickupPlace,
                                  overflow: TextOverflow.ellipsis))),
                          DataCell(Text(t.pax)),
                          DataCell(Text(t.phone)),
                          DataCell(Text(t.balanceFormatted,
                              style: TextStyle(
                                color: t.balance > 0
                                    ? AppConfig.warningColor
                                    : AppConfig.successColor,
                                fontWeight: FontWeight.bold,
                              ))),
                          DataCell(SizedBox(
                              width: 100,
                              child: Text(t.notes,
                                  overflow: TextOverflow.ellipsis))),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppConfig.dtPrimary, size: 24),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  color: AppConfig.textLight, fontSize: 11)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.bold, color: color)),
        Text(label,
            style: const TextStyle(color: AppConfig.textLight, fontSize: 12)),
      ],
    );
  }

  Future<void> _downloadTourPdf(
    Tour tour,
    List<Ticket> tickets,
    dynamic driver,
    dynamic guide,
    int totalAdult,
    int totalChild,
    int totalBaby,
  ) async {
    final pdf = DtPdfService();
    final bytes = await pdf.generateTourManifestPdf(
      tourName: tour.tourName,
      tourDate: tour.tourDate,
      tourLanguage: tour.tourLanguage,
      driverName: driver?.name ?? '-',
      guideName: guide?.name ?? '-',
      tickets: tickets,
      totalAdult: totalAdult,
      totalChild: totalChild,
      totalBaby: totalBaby,
    );
    await pdf.sharePdf(bytes, 'tur_${tour.tourName.replaceAll(' ', '_')}');
  }
}




