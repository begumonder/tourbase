import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dt/dt_ticket_provider.dart';
import '../../providers/dt/dt_agency_provider.dart';
import '../../models/ticket_model.dart';
import '../../services/dt/dt_pdf_service.dart';
import 'package:easy_localization/easy_localization.dart';

class ManualTicketScreen extends StatefulWidget {
  const ManualTicketScreen({super.key});

  @override
  State<ManualTicketScreen> createState() => _ManualTicketScreenState();
}

class _ManualTicketScreenState extends State<ManualTicketScreen> {
  final _nameCtrl = TextEditingController();
  final _tourCtrl = TextEditingController();
  final _hotelCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _paxCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  final _totalCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  
  bool _isCreating = false;
  String _nextNo = '...';
  int? _selectedAgencyId;
  String _selectedCurrency = 'EUR';
  dynamic _selectedPendingTicketId;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = '+7 ';
    _loadNext();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DtAgencyProvider>().fetchAgencies();
    });
    
    _totalCtrl.addListener(_calcBalance);
    _depositCtrl.addListener(_calcBalance);
  }

  void _calcBalance() {
    final t = double.tryParse(_totalCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final d = double.tryParse(_depositCtrl.text.replaceAll(',', '.')) ?? 0.0;
    _balanceCtrl.text = (t - d).toStringAsFixed(2);
  }

  @override
  void dispose() {
    _totalCtrl.removeListener(_calcBalance);
    _depositCtrl.removeListener(_calcBalance);
    for (final c in [_nameCtrl, _tourCtrl, _hotelCtrl, _dateCtrl,
      _phoneCtrl, _paxCtrl, _pickupCtrl, _balanceCtrl, _notesCtrl, _totalCtrl, _depositCtrl,]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNext() async {
    final no = await context.read<DtTicketProvider>().getNextTicketNo();
    if (mounted) setState(() => _nextNo = no);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Müşteri adı zorunludur')));
      return;
    }
    setState(() => _isCreating = true);
    try {
      final auth = context.read<AuthProvider>();
      final provider = context.read<DtTicketProvider>();
      final ticketNo = await provider.getNextTicketNo();

      final ticket = Ticket(
        id: '',
        ticketNo: ticketNo,
        companyId: auth.currentUser?.companyId ?? 0,
        customerName: _nameCtrl.text.trim(),
        tourType: _tourCtrl.text.trim(),
        hotel: _hotelCtrl.text.trim(),
        date: _dateCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        pax: _paxCtrl.text.trim(),
        pickupPlace: _pickupCtrl.text.trim(),
        total: double.tryParse(
                _totalCtrl.text.replaceAll(RegExp(r'[^0-9.]'), '')) ??
            0.0,
        deposit: double.tryParse(
                _depositCtrl.text.replaceAll(RegExp(r'[^0-9.]'), '')) ??
            0.0,
        balance: double.tryParse(
                _balanceCtrl.text.replaceAll(RegExp(r'[^0-9.]'), '')) ??
            0.0,
        currency: _selectedCurrency,
        notes: _notesCtrl.text.trim(),
        agencyId: _selectedAgencyId,
        ticketType: 'online',
        createdAt: DateTime.now(),
      );

      final saved = await provider.addTicket(ticket);

      if (_selectedPendingTicketId != null) {
        await provider.deletePendingWebTicket(_selectedPendingTicketId);
      }

      final pdf = DtPdfService();
      final bytes = await pdf.generateTicketImage(saved);
      await pdf.sharePdf(bytes, 'bilet_${saved.ticketNo}', ext: 'jpg');

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Bilet oluşturuldu!')));
        provider.fetchTickets();
        context.go('/dt/tickets');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Hata: $e')));
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _showWordPressDialog() async {
    final auth = context.read<AuthProvider>();
    final companyId = auth.currentUser?.companyId ?? 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Google Form Bekleyen Siparişler'),
        content: SizedBox(
          width: 600,
          height: 400,
          child: FutureBuilder<List<Ticket>>(
            future: context.read<DtTicketProvider>().fetchPendingWordPressTickets(companyId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Hata: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
              }

              final tickets = snapshot.data ?? [];
              if (tickets.isEmpty) {
                return const Center(child: Text('Bekleyen form siparişi bulunamadı.'));
              }

              return ListView.builder(
                itemCount: tickets.length,
                itemBuilder: (context, index) {
                  final t = tickets[index];
                  return Card(
                    child: ListTile(
                      title: Text('${t.customerName} - ${t.tourType}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Tarih: ${t.date} | PAX: ${t.pax} | Telefon: ${t.phone}'),
                      trailing: ElevatedButton(
                        child: const Text('SEÇ'),
                        onPressed: () {
                          setState(() {
                            _selectedPendingTicketId = t.id;
                            _nameCtrl.text = t.customerName;
                            _tourCtrl.text = t.tourType;
                            _hotelCtrl.text = t.hotel;
                            _dateCtrl.text = t.date;
                            _phoneCtrl.text = t.phone;
                            _paxCtrl.text = t.pax;
                            _selectedCurrency = t.currency == 'TRY' ? 'TRY' : (t.currency == 'USD' ? 'USD' : 'EUR');
                            // notlar aktarılmıyor — Google Form'daki otomatik yazı bilette görünmesin
                          });
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Bilgiler forma aktarıldı!')),
                          );
                        },
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('KAPAT'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConfig.paddingLG),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go('/dt/tickets'),
                  ),
                  Text('dt_company.manual_ticket'.tr(),
                      style:
                          const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Chip(
                    label: Text('dt_company.next_no'.tr(args: [_nextNo])),
                    backgroundColor:
                        AppConfig.dtPrimary.withValues(alpha: 0.15),
                    labelStyle: const TextStyle(
                        color: AppConfig.dtPrimary,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('dt_company.ticket_info'.tr(),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ElevatedButton.icon(
                            onPressed: _showWordPressDialog,
                            icon: const Icon(Icons.cloud_download, size: 18),
                            label: const Text('Formdan Çek'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Consumer<DtAgencyProvider>(
                        builder: (context, ap, _) {
                          final agencies = ap.activeAgencies;
                          if (agencies.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DropdownButtonFormField<int>(
                              decoration: InputDecoration(
                                labelText: 'dt_company.agency'.tr(),
                                prefixIcon: const Icon(Icons.business_center,
                                    color: AppConfig.dtPrimary),
                              ),
                              value: _selectedAgencyId,
                              items: [
                                DropdownMenuItem<int>(
                                  value: null,
                                  child: Text('dt_company.agency_empty'.tr()),
                                ),
                                ...agencies.map((a) => DropdownMenuItem(
                                    value: a.id, child: Text(a.name))),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedAgencyId = v),
                            ),
                          );
                        },
                      ),
                      _row(_field('dt_company.customer_name'.tr(), _nameCtrl, Icons.person),
                          _field('dt_company.tour'.tr(), _tourCtrl, Icons.directions_bus)),
                      const SizedBox(height: 12),
                      _row(_field('dt_company.hotel'.tr(), _hotelCtrl, Icons.hotel),
                          _field('PAX (Kişi+Çocuk, örn: 2+1)', _paxCtrl, Icons.people)),
                      const SizedBox(height: 12),
                      _row(
                          _field('dt_company.pickup'.tr(), _pickupCtrl,
                              Icons.access_time),
                          _dateField('dt_company.date'.tr(), _dateCtrl,
                              Icons.calendar_today)),
                      const SizedBox(height: 12),
                      _row(_field('dt_company.total'.tr(), _totalCtrl, Icons.attach_money),
                          _field('dt_company.deposit'.tr(), _depositCtrl, Icons.money_off)),
                      const SizedBox(height: 12),
                      _row(_field('dt_company.phone'.tr(), _phoneCtrl, Icons.phone),
                          _balanceWithCurrency()),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'dt_company.notes'.tr(),
                          prefixIcon: const Icon(Icons.note_add),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.go('/dt/tickets'),
                      child: Text('dt_company.cancel'.tr()),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isCreating ? null : _save,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppConfig.dtPrimary),
                      child: _isCreating
                          ? const CircularProgressIndicator(
                              color: Colors.white)
                          : Text('dt_company.create_and_download'.tr(),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _balanceWithCurrency() {
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: DropdownButtonFormField<String>(
            value: _selectedCurrency,
            decoration: const InputDecoration(
              labelText: 'Döviz',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            ),
            items: const [
              DropdownMenuItem(value: 'EUR', child: Text('€ EUR')),
              DropdownMenuItem(value: 'USD', child: Text('\$ USD')),
              DropdownMenuItem(value: 'TRY', child: Text('₺ TRY')),
            ],
            onChanged: (v) => setState(() => _selectedCurrency = v ?? 'EUR'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: _field('dt_company.balance'.tr(), _balanceCtrl, Icons.payments)),
      ],
    );
  }

  Widget _row(Widget a, Widget b) => Row(
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b)
        ],
      );

  Widget _field(String label, TextEditingController ctrl, IconData icon) =>
      TextField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppConfig.dtPrimary),
        ),
      );

  Widget _dateField(String label, TextEditingController ctrl, IconData icon) =>
      TextField(
        controller: ctrl,
        readOnly: true,
        onTap: () async {
          final now = DateTime.now();
          final dt = await showDatePicker(
            context: context,
            initialDate: now,
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (dt != null) {
            ctrl.text = '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
          }
        },
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppConfig.dtPrimary),
        ),
      );
}




