import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dt/dt_ticket_provider.dart';
import '../../providers/dt/dt_agency_provider.dart';
import '../../models/ticket_model.dart';
import '../../services/dt/dt_groq_ai_service.dart';
import '../../services/dt/dt_pdf_service.dart';
import 'package:easy_localization/easy_localization.dart';

class CreateTicketScreen extends StatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  State<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends State<CreateTicketScreen> {
  final _rawCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _tourCtrl = TextEditingController();
  final _hotelCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _paxCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _isAILoading = false;
  bool _isCreating = false;
  String _nextNo = '...';
  int? _selectedAgencyId;
  String _selectedCurrency = 'USD';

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
    final b = t - d;
    if (_balanceCtrl.text != b.toStringAsFixed(2)) {
      _balanceCtrl.text = b.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _totalCtrl.removeListener(_calcBalance);
    _depositCtrl.removeListener(_calcBalance);
    for (final c in [
      _rawCtrl, _nameCtrl, _tourCtrl, _hotelCtrl, _dateCtrl,
      _phoneCtrl, _paxCtrl, _pickupCtrl, _totalCtrl, _depositCtrl,
      _balanceCtrl, _notesCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNext() async {
    final no = await context.read<DtTicketProvider>().getNextTicketNo();
    if (mounted) setState(() => _nextNo = no);
  }

  Future<void> _analyzeAI() async {
    if (_rawCtrl.text.trim().isEmpty) return;
    setState(() => _isAILoading = true);
    try {
      final data = await DtGroqAIService(apiKey: AppConfig.groqApiKey)
          .parseTicketFromMessage(_rawCtrl.text);
      setState(() {
        _nameCtrl.text = data['musteri_adi'] ?? '';
        _tourCtrl.text = data['tur'] ?? '';
        _hotelCtrl.text = data['otel'] ?? '';
        final d = data['tarih'] ?? '';
        _dateCtrl.text = d.length > 10 ? d.substring(0, 10) : d;
        _phoneCtrl.text = data['telefon'] ?? '';
        _paxCtrl.text = data['pax'] ?? '';
        _pickupCtrl.text = (data['pickup'] ?? '')
            .replaceAll(RegExp(r'\d{2}\.\d{2}\.\d{4}'), '')
            .trim();
        _totalCtrl.text = data['total'] ?? '';
        _depositCtrl.text = data['deposit'] ?? '0';
        _balanceCtrl.text = data['balance'] ?? '';
        // Para birimi AI'dan geldiyse güncelle
        final cur = data['currency'] ?? '';
        if (['USD', 'EUR', 'TRY'].contains(cur)) {
          _selectedCurrency = cur;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('AI Hatası: $e')));
      }
    } finally {
      if (mounted) setState(() => _isAILoading = false);
    }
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
                  Text('dt_company.create_ticket'.tr(),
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

              // AI Parse Paneli
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.psychology,
                              color: AppConfig.dtPrimary, size: 20),
                          const SizedBox(width: 8),
                          Text('dt_company.ai_fill'.tr(),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'dt_company.ai_desc'.tr(),
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _rawCtrl,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText:
                              'Örn: Oxana Shpironok  Meri hotel  2  White yacht  16:00  140.00\$  79245674641  Tg  0  140.00\$',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isAILoading ? null : _analyzeAI,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppConfig.dtPrimary),
                          icon: _isAILoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.auto_fix_high),
                          label: Text(_isAILoading
                              ? 'dt_company.ai_analyzing'.tr()
                              : 'dt_company.ai_button'.tr()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Bilet Bilgileri Formu
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('dt_company.ticket_info'.tr(),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      // Firma seçimi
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
                          _field('dt_company.pickup'.tr(), _pickupCtrl, Icons.access_time),
                          _dateField('dt_company.date'.tr(), _dateCtrl,
                              Icons.calendar_today)),
                      const SizedBox(height: 12),
                      _row(_field('dt_company.phone'.tr(), _phoneCtrl, Icons.phone),
                          _currencyDropdown()),
                      const SizedBox(height: 12),
                      // Total | Deposit
                      _row(
                          _field('dt_company.total'.tr(), _totalCtrl,
                              Icons.attach_money),
                          _field('dt_company.deposit'.tr(), _depositCtrl,
                              Icons.money_off)),
                      const SizedBox(height: 12),
                      // Balance — otomatik hesaplanan
                      _field('dt_company.balance'.tr(),
                          _balanceCtrl, Icons.payments),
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
                          ? const CircularProgressIndicator(color: Colors.white)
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

  Widget _currencyDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCurrency,
      decoration: const InputDecoration(
        labelText: 'Para Birimi',
        prefixIcon: Icon(Icons.currency_exchange, color: AppConfig.dtPrimary),
      ),
      items: const [
        DropdownMenuItem(value: 'USD', child: Text('\$ USD')),
        DropdownMenuItem(value: 'EUR', child: Text('€ EUR')),
        DropdownMenuItem(value: 'TRY', child: Text('₺ TRY')),
      ],
      onChanged: (v) => setState(() => _selectedCurrency = v ?? 'USD'),
    );
  }

  Widget _row(Widget a, Widget b) => Row(
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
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
