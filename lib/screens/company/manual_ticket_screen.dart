import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ticket_provider.dart';
import '../../providers/agency_provider.dart';
import '../../models/ticket_model.dart';
import '../../services/pdf_services.dart';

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

  bool _isCreating = false;
  String _nextNo = '...';
  int? _selectedAgencyId;
  String _selectedCurrency = 'EUR';

  @override
  void initState() {
    super.initState();
    _loadNext();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AgencyProvider>().fetchAgencies();
    });
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _tourCtrl, _hotelCtrl, _dateCtrl,
      _phoneCtrl, _paxCtrl, _pickupCtrl, _balanceCtrl, _notesCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNext() async {
    final no = await context.read<TicketProvider>().getNextTicketNo();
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
      final provider = context.read<TicketProvider>();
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
        balance: double.tryParse(
                _balanceCtrl.text.replaceAll(RegExp(r'[^0-9.]'), '')) ??
            0.0,
        currency: _selectedCurrency,
        notes: _notesCtrl.text.trim(),
        agencyId: _selectedAgencyId,
        ticketType: 'manual',
        createdAt: DateTime.now(),
      );

      final saved = await provider.addTicket(ticket);

      final pdf = PdfService();
      final bytes = await pdf.generateTicketImage(saved);
      await pdf.sharePdf(bytes, 'bilet_${saved.ticketNo}', ext: 'jpg');

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Bilet oluşturuldu!')));
        context.go('/company/tickets');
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
                    onPressed: () => context.go('/company/tickets'),
                  ),
                  const Text('Bilet Kes',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Chip(
                    label: Text('Sıradaki No: $_nextNo'),
                    backgroundColor:
                        AppConfig.primaryGreen.withValues(alpha: 0.15),
                    labelStyle: const TextStyle(
                        color: AppConfig.primaryGreen,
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
                      const Text('Bilet Bilgileri',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Consumer<AgencyProvider>(
                        builder: (context, ap, _) {
                          final agencies = ap.activeAgencies;
                          if (agencies.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DropdownButtonFormField<int>(
                              decoration: const InputDecoration(
                                labelText: 'Çalışılan Firma - İsteğe Bağlı',
                                prefixIcon: Icon(Icons.business_center,
                                    color: AppConfig.primaryGreen),
                              ),
                              value: _selectedAgencyId,
                              items: [
                                const DropdownMenuItem<int>(
                                  value: null,
                                  child: Text('Seçiniz (Boş Bırakılabilir)'),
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
                      _row(_field('Müşteri Adı', _nameCtrl, Icons.person),
                          _field('Tur / Aktivite', _tourCtrl, Icons.directions_bus)),
                      const SizedBox(height: 12),
                      _row(_field('Otel / Oda', _hotelCtrl, Icons.hotel),
                          _field('PAX (Kişi+Çocuk, örn: 2+1)', _paxCtrl, Icons.people)),
                      const SizedBox(height: 12),
                      _row(
                          _field('Alınış Yeri ve Saati', _pickupCtrl,
                              Icons.access_time),
                          _field('Tarih (GG.AA.YYYY)', _dateCtrl,
                              Icons.calendar_today)),
                      const SizedBox(height: 12),
                      _row(_field('Telefon', _phoneCtrl, Icons.phone),
                          _balanceWithCurrency()),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Notlar',
                          prefixIcon: Icon(Icons.note_add),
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
                      onPressed: () => context.go('/company/tickets'),
                      child: const Text('İPTAL'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isCreating ? null : _save,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppConfig.primaryGreen),
                      child: _isCreating
                          ? const CircularProgressIndicator(
                              color: Colors.white)
                          : const Text('BİLETİ KES VE JPG İNDİR',
                              style: TextStyle(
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
        Expanded(child: _field('Kalan Ödeme', _balanceCtrl, Icons.payments)),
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
          prefixIcon: Icon(icon, color: AppConfig.primaryGreen),
        ),
      );
}
