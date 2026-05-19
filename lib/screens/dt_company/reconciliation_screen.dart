import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/ticket_model.dart';
import '../../models/payment_model.dart';
import '../../providers/dt/dt_ticket_provider.dart';
import '../../providers/dt/dt_agency_provider.dart';
import '../../providers/dt/dt_payment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/agency_model.dart';
import '../../services/dt/dt_pdf_service.dart';
import '../../widgets/dt_ticket_preview_dialog.dart';

class ReconciliationScreen extends StatefulWidget {
  const ReconciliationScreen({super.key});

  @override
  State<ReconciliationScreen> createState() => _ReconciliationScreenState();
}

class _ReconciliationScreenState extends State<ReconciliationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DtTicketProvider>().fetchTickets();
      context.read<DtAgencyProvider>().fetchAgencies();
      context.read<DtPaymentProvider>().fetchPayments();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<DtTicketProvider, DtAgencyProvider, DtPaymentProvider>(
      builder: (context, ticketProv, agencyProv, paymentProv, _) {
        final tickets = ticketProv.onlineTickets;
        final agencies = agencyProv.agencies;

        final Map<int?, List<Ticket>> grouped = {};
        for (final t in tickets) {
          grouped.putIfAbsent(t.agencyId, () => []).add(t);
        }

        final Map<String, double> totals = {};
        for (final t in tickets) {
          totals[t.currency] = (totals[t.currency] ?? 0) + t.balance;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConfig.paddingLG),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Mutabakat',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  ElevatedButton.icon(
                    onPressed: tickets.isEmpty
                        ? null
                        : () async {
                            final pdf = DtPdfService();
                            final bytes =
                                await pdf.generateReconciliationPdf(tickets);
                            await pdf.sharePdf(bytes, 'mutabakat_tum_firmalar');
                          },
                    icon: const Icon(Icons.download),
                    label: const Text('Tümünü İndir'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppConfig.dtPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _SummaryCard(
                    label: 'Toplam Bilet',
                    value: tickets.length.toString(),
                    icon: Icons.confirmation_number,
                    color: AppConfig.dtPrimary,
                  ),
                  ...totals.entries.map((e) => _SummaryCard(
                        label: 'Toplam ${e.key}',
                        value: _fmtAmount(e.value, e.key),
                        icon: _currencyIcon(e.key),
                        color: AppConfig.accentOrange,
                      )),
                  _SummaryCard(
                    label: 'Ödeme Bekleyen',
                    value:
                        tickets.where((t) => t.balance > 0).length.toString(),
                    icon: Icons.pending,
                    color: AppConfig.warningColor,
                  ),
                  _SummaryCard(
                    label: 'Ödemesi Tamam',
                    value:
                        tickets.where((t) => t.balance == 0).length.toString(),
                    icon: Icons.check_circle,
                    color: AppConfig.successColor,
                  ),
                ],
              ),
              const SizedBox(height: 32),
              if (grouped.isEmpty)
                const Center(child: Text('Henüz bilet yok.'))
              else
                ...grouped.entries.map((entry) {
                  final agencyId = entry.key;
                  final agencyTickets = entry.value;
                  final agency = agencyId != null
                      ? agencies.firstWhere(
                          (a) => a.id == agencyId,
                          orElse: () => Agency(
                              id: agencyId,
                              companyId: 0,
                              name: 'Firma #$agencyId'),
                        )
                      : null;

                  final agencyName =
                      agency?.name ?? 'Firmaya Bağlı Olmayan Biletler';

                  final Map<String, double> agencyTotals = {};
                  for (final t in agencyTickets) {
                    agencyTotals[t.currency] =
                        (agencyTotals[t.currency] ?? 0) + t.balance;
                  }

                  final agencyPayments = agencyId != null
                      ? paymentProv.paymentsForAgency(agencyId)
                      : <Payment>[];
                  final paidTotals = agencyId != null
                      ? paymentProv.totalPaidForAgency(agencyId)
                      : <String, double>{};

                  return _AgencySection(
                    agencyId: agencyId,
                    agencyName: agencyName,
                    tickets: agencyTickets,
                    totals: agencyTotals,
                    payments: agencyPayments,
                    paidTotals: paidTotals,
                    onDownloadPdf: () async {
                      final pdf = DtPdfService();
                      final bytes = await pdf.generateReconciliationPdf(
                        agencyTickets,
                        agencyName: agencyName,
                      );
                      final safeName = agencyName
                          .toLowerCase()
                          .replaceAll(RegExp(r'[^a-z0-9]'), '_');
                      await pdf.sharePdf(bytes, 'mutabakat_$safeName');
                    },
                    onDownloadExcel: () async {
                      final pdf = DtPdfService();
                      final bytes = await pdf.generateExcel(agencyTickets);
                      final safeName = agencyName
                          .toLowerCase()
                          .replaceAll(RegExp(r'[^a-z0-9]'), '_');
                      await pdf.sharePdf(bytes, 'mutabakat_$safeName', ext: 'xlsx');
                    },
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  String _fmtAmount(double v, String currency) {
    final sym = currency == 'USD'
        ? '\$'
        : currency == 'TRY'
            ? '₺'
            : '€';
    return '${v.toStringAsFixed(2)} $sym';
  }

  IconData _currencyIcon(String currency) {
    switch (currency) {
      case 'USD':
        return Icons.attach_money;
      case 'TRY':
        return Icons.currency_lira;
      default:
        return Icons.euro;
    }
  }
}

class _AgencySection extends StatefulWidget {
  final int? agencyId;
  final String agencyName;
  final List<Ticket> tickets;
  final Map<String, double> totals;
  final List<Payment> payments;
  final Map<String, double> paidTotals;
  final VoidCallback onDownloadPdf;
  final VoidCallback onDownloadExcel;

  const _AgencySection({
    required this.agencyId,
    required this.agencyName,
    required this.tickets,
    required this.totals,
    required this.payments,
    required this.paidTotals,
    required this.onDownloadPdf,
    required this.onDownloadExcel,
  });

  @override
  State<_AgencySection> createState() => _AgencySectionState();
}

class _AgencySectionState extends State<_AgencySection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConfig.radiusMD),
        side: const BorderSide(color: AppConfig.borderColor),
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppConfig.radiusMD)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppConfig.dtPrimary.withValues(alpha: 0.08),
                borderRadius: _expanded
                    ? const BorderRadius.vertical(
                        top: Radius.circular(AppConfig.radiusMD))
                    : BorderRadius.circular(AppConfig.radiusMD),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.business,
                          color: AppConfig.dtPrimary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.agencyName,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppConfig.dtPrimary),
                        ),
                      ),
                      if (widget.agencyId != null)
                        IconButton(
                          tooltip: 'Ödeme Ekle',
                          icon: const Icon(Icons.add_card,
                              color: AppConfig.successColor),
                          onPressed: () => _showAddPaymentDialog(context),
                        ),
                      IconButton(
                        tooltip: 'Excel İndir',
                        icon: const Icon(Icons.table_chart,
                            color: AppConfig.dtPrimary),
                        onPressed: widget.onDownloadExcel,
                      ),
                      IconButton(
                        tooltip: 'PDF İndir',
                        icon: const Icon(Icons.picture_as_pdf,
                            color: AppConfig.accentOrange),
                        onPressed: widget.onDownloadPdf,
                      ),
                      Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        color: AppConfig.textLight,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Toplam borç
                      ...widget.totals.entries.map((e) => _badge(
                          'Borç: ${_fmtAmount(e.value, e.key)}',
                          AppConfig.warningColor)),
                      // Toplam ödenen
                      ...widget.paidTotals.entries.map((e) => _badge(
                          'Ödenen: ${_fmtAmount(e.value, e.key)}',
                          AppConfig.successColor)),
                      // Kalan
                      ...widget.totals.entries.map((e) {
                        final paid = widget.paidTotals[e.key] ?? 0;
                        final remaining = e.value - paid;
                        return _badge(
                            'Kalan: ${_fmtAmount(remaining, e.key)}',
                            remaining > 0
                                ? AppConfig.accentOrange
                                : AppConfig.successColor);
                      }),
                      _badge('${widget.tickets.length} bilet',
                          AppConfig.dtPrimary),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_expanded) ...[
            // Biletler tablosu
            Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 16,
                  headingRowColor: WidgetStateProperty.all(
                      AppConfig.dtPrimary.withValues(alpha: 0.05)),
                  columns: const [
                    DataColumn(label: Text('No')),
                    DataColumn(label: Text('Müşteri')),
                    DataColumn(label: Text('Tur')),
                    DataColumn(label: Text('Otel')),
                    DataColumn(label: Text('Tarih')),
                    DataColumn(label: Text('PAX')),
                    DataColumn(label: Text('Balance'), numeric: true),
                    DataColumn(label: Text('Notlar')),
                    DataColumn(label: Text('İşlemler')),
                  ],
                  rows: widget.tickets.map((t) {
                    final isPositive = t.balance > 0;
                    return DataRow(cells: [
                      DataCell(SizedBox(
                        width: 50,
                        child: Text(t.ticketNo,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      )),
                      DataCell(SizedBox(
                        width: 120,
                        child: Text(t.customerName,
                            overflow: TextOverflow.ellipsis),
                      )),
                      DataCell(SizedBox(
                        width: 130,
                        child:
                            Text(t.tourType, overflow: TextOverflow.ellipsis),
                      )),
                      DataCell(SizedBox(
                        width: 100,
                        child: Text(t.hotel, overflow: TextOverflow.ellipsis),
                      )),
                      DataCell(Text(t.date)),
                      DataCell(Text(t.pax)),
                      DataCell(Text(
                        t.balanceFormatted,
                        style: TextStyle(
                          color: isPositive
                              ? AppConfig.warningColor
                              : AppConfig.successColor,
                          fontWeight: FontWeight.bold,
                        ),
                      )),
                      DataCell(SizedBox(
                        width: 120,
                        child: Text(t.notes, overflow: TextOverflow.ellipsis),
                      )),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Düzenle',
                            icon: const Icon(Icons.edit,
                                size: 18, color: AppConfig.dtPrimary),
                            onPressed: () => _showEditDialog(context, t),
                          ),
                          IconButton(
                            tooltip: 'JPG Önizleme',
                            icon: const Icon(Icons.image,
                                size: 18, color: Colors.blue),
                            onPressed: () {
                              showDtTicketPreviewDialog(context, t);
                            },
                          ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),

            // Ödemeler bölümü
            if (widget.payments.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.payments,
                        color: AppConfig.successColor, size: 18),
                    const SizedBox(width: 8),
                    const Text('Ödemeler',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 24,
                    headingRowColor: WidgetStateProperty.all(
                        AppConfig.successColor.withValues(alpha: 0.08)),
                    columns: const [
                      DataColumn(label: Text('Tarih')),
                      DataColumn(label: Text('Miktar'), numeric: true),
                      DataColumn(label: Text('Not')),
                      DataColumn(label: Text('Sil')),
                    ],
                    rows: widget.payments.map((p) {
                      return DataRow(cells: [
                        DataCell(Text(p.paymentDate)),
                        DataCell(Text(p.amountFormatted,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppConfig.successColor))),
                        DataCell(SizedBox(
                          width: 150,
                          child:
                              Text(p.notes, overflow: TextOverflow.ellipsis),
                        )),
                        DataCell(IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: AppConfig.warningColor),
                          onPressed: () async {
                            await context
                                .read<DtPaymentProvider>()
                                .deletePayment(p.id);
                          },
                        )),
                      ]);
                    }).toList(),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  void _showAddPaymentDialog(BuildContext context) {
    final amountCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String selectedCurrency = 'EUR';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Ödeme Ekle – ${widget.agencyName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Miktar',
                        prefixIcon: Icon(Icons.payments),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 100,
                    child: DropdownButtonFormField<String>(
                      value: selectedCurrency,
                      decoration: const InputDecoration(labelText: 'Döviz'),
                      items: const [
                        DropdownMenuItem(value: 'EUR', child: Text('€')),
                        DropdownMenuItem(value: 'USD', child: Text('\$')),
                        DropdownMenuItem(value: 'TRY', child: Text('₺')),
                      ],
                      onChanged: (v) =>
                          setS(() => selectedCurrency = v ?? 'EUR'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: dateCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ödeme Tarihi (GG.AA.YYYY)',
                  prefixIcon: Icon(Icons.calendar_today),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Not (Nakit, Havale vb.)',
                  prefixIcon: Icon(Icons.note),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppConfig.successColor),
              onPressed: () async {
                final amount = double.tryParse(
                    amountCtrl.text.replaceAll(RegExp(r'[^0-9.]'), ''));
                if (amount == null || amount <= 0) return;
                final auth = context.read<AuthProvider>();
                await context.read<DtPaymentProvider>().addPayment(Payment(
                      id: 0,
                      companyId: auth.currentUser?.companyId ?? 0,
                      agencyId: widget.agencyId!,
                      amount: amount,
                      currency: selectedCurrency,
                      paymentDate: dateCtrl.text.trim(),
                      notes: notesCtrl.text.trim(),
                    ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Ödemeyi Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, Ticket ticket) {
    final balanceCtrl = TextEditingController(text: ticket.balance.toString());
    final notesCtrl = TextEditingController(text: ticket.notes);
    String selectedCurrency = ticket.currency;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Bilet Düzenle – ${ticket.ticketNo}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedCurrency,
                decoration: const InputDecoration(
                  labelText: 'Para Birimi',
                  prefixIcon: Icon(Icons.currency_exchange),
                ),
                items: const [
                  DropdownMenuItem(value: 'EUR', child: Text('€ EUR – Euro')),
                  DropdownMenuItem(value: 'USD', child: Text('\$ USD – Dolar')),
                  DropdownMenuItem(
                      value: 'TRY', child: Text('₺ TRY – Türk Lirası')),
                ],
                onChanged: (v) => setS(() => selectedCurrency = v ?? 'EUR'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: balanceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Balance',
                  prefixIcon: const Icon(Icons.payments),
                  suffixText: selectedCurrency,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notlar',
                  prefixIcon: Icon(Icons.note),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppConfig.dtPrimary),
              onPressed: () async {
                final updated = ticket.copyWith(
                  balance: double.tryParse(balanceCtrl.text
                          .replaceAll(RegExp(r'[^0-9.]'), '')) ??
                      ticket.balance,
                  currency: selectedCurrency,
                  notes: notesCtrl.text.trim(),
                );
                await context.read<DtTicketProvider>().updateTicket(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtAmount(double v, String currency) {
    final sym = currency == 'USD'
        ? '\$'
        : currency == 'TRY'
            ? '₺'
            : '€';
    return '${v.toStringAsFixed(2)} $sym';
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(AppConfig.paddingLG),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppConfig.radiusMD),
        border: Border.all(color: AppConfig.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(value,
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(color: AppConfig.textLight, fontSize: 12)),
        ],
      ),
    );
  }
}




