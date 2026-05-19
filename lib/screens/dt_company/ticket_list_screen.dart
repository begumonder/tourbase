import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:data_table_2/data_table_2.dart';
import '../../config/app_config.dart';
import '../../providers/dt/dt_ticket_provider.dart';
import '../../models/ticket_model.dart';
import '../../services/dt/dt_pdf_service.dart';
import '../../widgets/dt_ticket_preview_dialog.dart';
import 'package:easy_localization/easy_localization.dart';

class TicketListScreen extends StatefulWidget {
  const TicketListScreen({super.key});

  @override
  State<TicketListScreen> createState() => _TicketListScreenState();
}

class _TicketListScreenState extends State<TicketListScreen> {
  final _searchCtrl = TextEditingController();
  final _pdf = DtPdfService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<DtTicketProvider>();
      provider.setSearchQuery('');
      _searchCtrl.clear();
      provider.fetchTickets();
    });
  }

  void _refresh() {
    _searchCtrl.clear();
    context.read<DtTicketProvider>()
      ..setSearchQuery('')
      ..fetchTickets();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 700;
        return Padding(
          padding: EdgeInsets.all(isMobile ? 12 : AppConfig.paddingLG),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, isMobile),
              const SizedBox(height: 12),
              _buildSearchBar(context, isMobile),
              const SizedBox(height: 16),
              Expanded(
                child: Consumer<DtTicketProvider>(
                  builder: (context, provider, _) {
                    if (provider.isLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (provider.error != null) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, size: 64, color: AppConfig.errorColor),
                            const SizedBox(height: 16),
                            Text(
                              'Veri yüklenemedi:\n${provider.error}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppConfig.errorColor, fontSize: 14),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _refresh,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Tekrar Dene'),
                            ),
                          ],
                        ),
                      );
                    }
                    final tickets = provider.filteredTickets;
                    if (tickets.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox, size: 64,
                                color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text('tickets.no_tickets'.tr(),
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 16)),
                            const SizedBox(height: 16),
                            TextButton.icon(
                              onPressed: _refresh,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Yenile'),
                            ),
                          ],
                        ),
                      );
                    }
                    if (isMobile) {
                      return _buildMobileList(context, tickets, provider);
                    }
                    return _buildDesktopTable(context, tickets, provider);
                  },
                ),
              ),
              _buildTotals(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    return Row(
      children: [
        const Text('Online Biletler',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        _iconBtn(
          icon: Icons.refresh,
          color: AppConfig.dtPrimary,
          tooltip: 'Yenile',
          onPressed: _refresh,
        ),
        const SizedBox(width: 8),
        Consumer<DtTicketProvider>(
          builder: (_, p, __) => Chip(
            label: Text('${p.filteredTickets.length} kayıt',
                style: const TextStyle(fontSize: 12, color: AppConfig.dtPrimary)),
            backgroundColor: AppConfig.dtPrimary.withValues(alpha: 0.1),
            padding: EdgeInsets.zero,
          ),
        ),
        const Spacer(),
        if (!isMobile) ...[
          Consumer<DtTicketProvider>(
            builder: (context, provider, _) => Row(
              children: [
                _iconBtn(
                  icon: Icons.picture_as_pdf,
                  color: AppConfig.accentOrange,
                  tooltip: 'tickets.download_pdf'.tr(),
                  onPressed: provider.filteredTickets.isEmpty ? null : () async {
                    try {
                      final bytes = await _pdf.generateReconciliationPdf(provider.filteredTickets);
                      await _pdf.sharePdf(bytes, 'mutabakat');
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('PDF hatası: $e')));
                      }
                    }
                  },
                ),
                const SizedBox(width: 8),
                _iconBtn(
                  icon: Icons.table_chart,
                  color: AppConfig.dtPrimary,
                  tooltip: 'tickets.download_excel'.tr(),
                  onPressed: provider.filteredTickets.isEmpty ? null : () async {
                    try {
                      final bytes = await _pdf.generateExcel(provider.filteredTickets);
                      await _pdf.sharePdf(bytes, 'bilet_listesi', ext: 'xlsx');
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Excel hatası: $e')));
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
        ElevatedButton.icon(
          onPressed: () => context.go('/dt/tickets/create'),
          icon: const Icon(Icons.add, size: 18),
          label: Text(isMobile ? 'tickets.new'.tr() : 'tickets.new_ticket'.tr()),
          style: ElevatedButton.styleFrom(
              backgroundColor: AppConfig.dtPrimary,
              padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 16, vertical: 10)),
        ),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isMobile) {
    return TextField(
      controller: _searchCtrl,
      decoration: InputDecoration(
        hintText: 'tickets.search_hint'.tr(),
        prefixIcon: const Icon(Icons.search),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConfig.radiusSM)),
      ),
      onChanged: (v) => context.read<DtTicketProvider>().setSearchQuery(v),
    );
  }

  /// Mobil: kart listesi
  Widget _buildMobileList(
      BuildContext context, List<Ticket> tickets, DtTicketProvider provider) {
    return ListView.separated(
      itemCount: tickets.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final t = tickets[i];
        return Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConfig.radiusMD)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bilet no + İşlemler
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppConfig.dtPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('#${t.ticketNo}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppConfig.dtPrimary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(t.balanceFormatted,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppConfig.dtPrimary)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Müşteri adı
                Text(t.customerName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),

                // Tur
                _infoRow(Icons.directions_bus, t.tourType),
                if (t.hotel.isNotEmpty) _infoRow(Icons.hotel, t.hotel),
                _infoRow(Icons.calendar_today, '${t.date}  •  PAX: ${t.pax}'),
                if (t.pickupPlace.isNotEmpty)
                  _infoRow(Icons.access_time, t.pickupPlace),

                const SizedBox(height: 10),

                // Butonlar
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          showDtTicketPreviewDialog(context, t);
                        },
                        icon: const Icon(Icons.image, size: 16),
                        label: Text('tickets.ticket'.tr()),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.blue,
                            padding: const EdgeInsets.symmetric(vertical: 8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.go('/dt/tickets/edit/${t.id}'),
                        icon: const Icon(Icons.edit, size: 16),
                        label: Text('tickets.edit'.tr()),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppConfig.dtPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      color: AppConfig.errorColor,
                      onPressed: () => _confirmDelete(context, t, provider),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 6),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                  overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  /// Masaüstü: tablo
  Widget _buildDesktopTable(
      BuildContext context, List<Ticket> tickets, DtTicketProvider provider) {
    return Card(
      child: DataTable2(
        columnSpacing: 12,
        horizontalMargin: 16,
        minWidth: 1000,
        headingRowColor: WidgetStateProperty.all(
          AppConfig.dtPrimary.withValues(alpha: 0.05),
        ),
        columns: [
          DataColumn2(label: Text('tickets.col_no'.tr()), fixedWidth: 60),
          DataColumn2(label: Text('tickets.col_customer'.tr()), size: ColumnSize.L),
          DataColumn2(label: Text('tickets.col_tour'.tr())),
          DataColumn2(label: Text('tickets.col_hotel'.tr())),
          DataColumn2(label: Text('tickets.col_date'.tr()), fixedWidth: 100),
          DataColumn2(label: Text('tickets.col_pax'.tr()), fixedWidth: 55),
          DataColumn2(label: Text('tickets.col_balance'.tr()), fixedWidth: 90),
          DataColumn2(label: Text('tickets.col_notes'.tr())),
          DataColumn2(label: Text('tickets.col_actions'.tr()), fixedWidth: 130),
        ],
        rows: tickets.map((t) => _buildRow(context, t, provider)).toList(),
      ),
    );
  }

  Widget _buildTotals() {
    return Consumer<DtTicketProvider>(
      builder: (context, provider, _) {
        final Map<String, double> totals = {};
        for (final t in provider.filteredTickets) {
          totals[t.currency] = (totals[t.currency] ?? 0) + t.balance;
        }
        if (totals.isEmpty) return const SizedBox.shrink();
        final totalsText = totals.entries.map((e) {
          final sym =
              e.key == 'USD' ? '\$' : e.key == 'TRY' ? '₺' : '€';
          return '${e.value.toStringAsFixed(2)} $sym';
        }).join('  |  ');
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'tickets.total'.tr(args: [totalsText]),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppConfig.dtPrimary,
            ),
            textAlign: TextAlign.right,
          ),
        );
      },
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }

  DataRow2 _buildRow(
      BuildContext context, Ticket t, DtTicketProvider provider) {
    return DataRow2(
      cells: [
        DataCell(Text(t.ticketNo,
            style: const TextStyle(fontWeight: FontWeight.w600))),
        DataCell(Text(t.customerName)),
        DataCell(Text(t.tourType,
            overflow: TextOverflow.ellipsis, maxLines: 1)),
        DataCell(Text(t.hotel,
            overflow: TextOverflow.ellipsis, maxLines: 1)),
        DataCell(Text(t.date)),
        DataCell(Text(t.pax)),
        DataCell(Text(t.balanceFormatted,
            style: const TextStyle(fontWeight: FontWeight.w600))),
        DataCell(Tooltip(
            message: t.notes,
            child: Text(t.notes,
                maxLines: 1, overflow: TextOverflow.ellipsis))),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.image, size: 18),
                color: Colors.blue,
                tooltip: 'tickets.download_jpg'.tr(),
                onPressed: () {
                  showDtTicketPreviewDialog(context, t);
                },
              ),
              IconButton(
                icon: const Icon(Icons.edit, size: 18),
                color: AppConfig.dtPrimary,
                tooltip: 'tickets.edit'.tr(),
                onPressed: () =>
                    context.go('/dt/tickets/edit/${t.id}'),
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 18),
                color: AppConfig.errorColor,
                tooltip: 'tickets.delete'.tr(),
                onPressed: () => _confirmDelete(context, t, provider),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmDelete(
      BuildContext context, Ticket t, DtTicketProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('tickets.delete_title'.tr()),
        content: Text(
            '”${t.ticketNo} – ${t.customerName}” silinecek. Emin misiniz?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('tickets.cancel'.tr())),
          ElevatedButton(
            onPressed: () async {
              await provider.deleteTicket(t.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppConfig.errorColor),
            child: Text('tickets.delete'.tr()),
          ),
        ],
      ),
    );
  }
}




