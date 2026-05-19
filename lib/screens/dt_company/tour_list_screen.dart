import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/tour_model.dart';
import '../../providers/dt/dt_tour_provider.dart';
import '../../providers/dt/dt_employee_provider.dart';

class TourListScreen extends StatefulWidget {
  const TourListScreen({super.key});

  @override
  State<TourListScreen> createState() => _TourListScreenState();
}

class _TourListScreenState extends State<TourListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DtTourProvider>().fetchTours();
      context.read<DtEmployeeProvider>().fetchEmployees();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<DtTourProvider, DtEmployeeProvider>(
      builder: (context, tourProv, empProv, _) {
        if (tourProv.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConfig.paddingLG),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Turlar',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  ElevatedButton.icon(
                    onPressed: () => context.go('/dt/tours/create'),
                    icon: const Icon(Icons.add),
                    label: const Text('Tur Oluştur'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppConfig.accentOrange),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (tourProv.tours.isEmpty)
                Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 60),
                      Icon(Icons.directions_bus,
                          size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text('Henüz tur oluşturulmamış.',
                          style: TextStyle(
                              color: AppConfig.textLight, fontSize: 16)),
                    ],
                  ),
                )
              else
                ...tourProv.tours.map((tour) => _buildTourCard(
                    context, tour, empProv, tourProv)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTourCard(BuildContext context, Tour tour,
      DtEmployeeProvider empProv, DtTourProvider tourProv) {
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

    return InkWell(
      onTap: () => context.go('/dt/tours/${tour.id}'),
      borderRadius: BorderRadius.circular(AppConfig.radiusMD),
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.radiusMD),
          side: const BorderSide(color: AppConfig.borderColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppConfig.paddingLG),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppConfig.accentOrange,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(tour.tourDate,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(tour.tourName,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppConfig.dtPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(tour.tourLanguage,
                        style: const TextStyle(
                            color: AppConfig.dtPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'delete') _confirmDelete(context, tour, tourProv);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'delete',
                          child: Text('Sil',
                              style: TextStyle(color: AppConfig.warningColor))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _infoChip(Icons.drive_eta, 'Åoför',
                      driver?.name ?? 'Atanmadı'),
                  _infoChip(Icons.record_voice_over, 'Rehber',
                      guide?.name ?? 'Atanmadı'),
                ],
              ),
              if (tour.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(tour.notes,
                    style: const TextStyle(
                        color: AppConfig.textLight, fontSize: 13)),
              ],
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('Detaylar için tıklayın →',
                    style: TextStyle(
                        color: AppConfig.dtPrimary,
                        fontSize: 12,
                        fontStyle: FontStyle.italic)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppConfig.dtPrimary),
        const SizedBox(width: 4),
        Text('$label: ', style: const TextStyle(color: AppConfig.textLight, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }

  void _confirmDelete(BuildContext context, Tour tour, DtTourProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Turu Sil'),
        content: Text('${tour.tourName} silinecek. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppConfig.warningColor),
            onPressed: () async {
              await provider.deleteTour(tour.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }
}




