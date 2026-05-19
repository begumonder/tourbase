import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/app_config.dart';
import '../../providers/dt/dt_ticket_provider.dart';
import '../../models/ticket_model.dart';
import 'package:easy_localization/easy_localization.dart';

class EditTicketScreen extends StatefulWidget {
  final String ticketId;
  const EditTicketScreen({super.key, required this.ticketId});

  @override
  State<EditTicketScreen> createState() => _EditTicketScreenState();
}

class _EditTicketScreenState extends State<EditTicketScreen> {
  Ticket? _ticket;
  bool _isLoading = true;
  bool _isSaving = false;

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
  String _selectedCurrency = 'USD';

  @override
  void initState() {
    super.initState();
    _loadTicket();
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

  Future<void> _loadTicket() async {
    try {
      final id = int.tryParse(widget.ticketId);
      if (id == null) throw Exception('Geçersiz ID');
      final response = await Supabase.instance.client
          .from('dt_tickets')
          .select()
          .eq('id', id)
          .single();
      final t = Ticket.fromJson(response);
      setState(() {
        _ticket = t;
        _nameCtrl.text = t.customerName;
        _tourCtrl.text = t.tourType;
        _hotelCtrl.text = t.hotel;
        _dateCtrl.text = t.date;
        _phoneCtrl.text = t.phone.isEmpty ? '+7 ' : t.phone;
        _paxCtrl.text = t.pax;
        _pickupCtrl.text = t.pickupPlace;
        _totalCtrl.text = t.total.toStringAsFixed(2);
        _depositCtrl.text = t.deposit.toStringAsFixed(2);
        _balanceCtrl.text = t.balance.toStringAsFixed(2);
        _notesCtrl.text = t.notes;
        _selectedCurrency = t.currency;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Yükleme hatası: $e')));
        context.go('/dt/tickets');
      }
    }
  }

  @override
  void dispose() {
    _totalCtrl.removeListener(_calcBalance);
    _depositCtrl.removeListener(_calcBalance);
    for (final c in [
      _nameCtrl, _tourCtrl, _hotelCtrl, _dateCtrl, _phoneCtrl,
      _paxCtrl, _pickupCtrl, _totalCtrl, _depositCtrl, _balanceCtrl, _notesCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_ticket == null || _nameCtrl.text.trim().isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final updated = _ticket!.copyWith(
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
      );
      await context.read<DtTicketProvider>().updateTicket(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bilet güncellendi!')));
        context.go('/dt/tickets');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Hata: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 12 : AppConfig.paddingLG),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Başlık
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => context.go('/dt/tickets'),
                      ),
                      Expanded(
                        child: Text(
                          'dt_company.edit_ticket'.tr() + ' — ${_ticket?.ticketNo}',
                          style: TextStyle(
                              fontSize: isMobile ? 16 : 22,
                              fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Form alanları
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 12 : AppConfig.paddingLG),
                      child: Column(
                        children: [
                          _pair(isMobile,
                            _field('dt_company.customer_name'.tr(), _nameCtrl, Icons.person),
                            _field('dt_company.tour'.tr(), _tourCtrl, Icons.directions_bus)),
                          const SizedBox(height: 12),
                          _pair(isMobile,
                            _field('dt_company.hotel'.tr(), _hotelCtrl, Icons.hotel),
                            _field('dt_company.pax'.tr(), _paxCtrl, Icons.people)),
                          const SizedBox(height: 12),
                          _pair(isMobile,
                            _field('dt_company.pickup'.tr(), _pickupCtrl, Icons.access_time),
                            _dateField('dt_company.date'.tr(), _dateCtrl, Icons.calendar_today)),
                          const SizedBox(height: 12),
                          _pair(isMobile,
                            _field('dt_company.phone'.tr(), _phoneCtrl, Icons.phone),
                            _currencyDropdown()),
                          const SizedBox(height: 12),
                          _pair(isMobile,
                            _field('dt_company.total'.tr(), _totalCtrl, Icons.attach_money),
                            _field('dt_company.deposit'.tr(), _depositCtrl, Icons.money_off)),
                          const SizedBox(height: 12),
                          _field('dt_company.balance'.tr(), _balanceCtrl, Icons.payments),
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
                  const SizedBox(height: 20),

                  // Butonlar
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.go('/dt/tickets'),
                          child: Text('dt_company.cancel'.tr()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppConfig.dtPrimary),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : Text('dt_company.save'.tr(),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Mobilde alt alta, masaüstünde yan yana
  Widget _pair(bool isMobile, Widget a, Widget b) {
    if (isMobile) {
      return Column(
        children: [a, const SizedBox(height: 12), b],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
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



