import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/tour_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tour_provider.dart';
import '../../providers/employee_provider.dart';

class CreateTourScreen extends StatefulWidget {
  const CreateTourScreen({super.key});

  @override
  State<CreateTourScreen> createState() => _CreateTourScreenState();
}

class _CreateTourScreenState extends State<CreateTourScreen> {
  final _nameCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _selectedLanguage = 'EN';
  int? _selectedDriverId;
  int? _selectedGuideId;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmployeeProvider>().fetchEmployees();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _dateCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tur adı ve tarih zorunludur')));
      return;
    }
    setState(() => _isCreating = true);
    try {
      final auth = context.read<AuthProvider>();
      await context.read<TourProvider>().addTour(Tour(
            id: 0,
            companyId: auth.currentUser?.companyId ?? 0,
            tourName: _nameCtrl.text.trim(),
            tourDate: _dateCtrl.text.trim(),
            tourLanguage: _selectedLanguage,
            driverId: _selectedDriverId,
            guideId: _selectedGuideId,
            notes: _notesCtrl.text.trim(),
          ));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Tur oluşturuldu!')));
        context.go('/company/tours');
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
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go('/company/tours'),
                  ),
                  const Text('Yeni Tur Oluştur',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Tur Bilgileri',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tur Adı',
                          prefixIcon:
                              Icon(Icons.directions_bus, color: AppConfig.primaryGreen),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _dateCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Tarih (GG.AA.YYYY)',
                                prefixIcon: Icon(Icons.calendar_today,
                                    color: AppConfig.primaryGreen),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 140,
                            child: DropdownButtonFormField<String>(
                              value: _selectedLanguage,
                              decoration: const InputDecoration(
                                labelText: 'Dil',
                                prefixIcon: Icon(Icons.language,
                                    color: AppConfig.primaryGreen),
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'EN', child: Text('🇬🇧 EN')),
                                DropdownMenuItem(
                                    value: 'TR', child: Text('🇹🇷 TR')),
                                DropdownMenuItem(
                                    value: 'RU', child: Text('🇷🇺 RU')),
                                DropdownMenuItem(
                                    value: 'DE', child: Text('🇩🇪 DE')),
                                DropdownMenuItem(
                                    value: 'FR', child: Text('🇫🇷 FR')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedLanguage = v ?? 'EN'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Consumer<EmployeeProvider>(
                        builder: (context, empProv, _) {
                          return Column(
                            children: [
                              DropdownButtonFormField<int>(
                                value: _selectedDriverId,
                                decoration: const InputDecoration(
                                  labelText: 'Şoför',
                                  prefixIcon: Icon(Icons.drive_eta,
                                      color: AppConfig.primaryGreen),
                                ),
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('Seçiniz'),
                                  ),
                                  ...empProv.drivers.map((d) =>
                                      DropdownMenuItem(
                                          value: d.id as int,
                                          child: Text(d.name))),
                                ],
                                onChanged: (v) =>
                                    setState(() => _selectedDriverId = v),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                value: _selectedGuideId,
                                decoration: const InputDecoration(
                                  labelText: 'Rehber',
                                  prefixIcon: Icon(Icons.record_voice_over,
                                      color: AppConfig.primaryGreen),
                                ),
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('Seçiniz'),
                                  ),
                                  ...empProv.guides.map((g) =>
                                      DropdownMenuItem(
                                          value: g.id as int,
                                          child: Text(g.name))),
                                ],
                                onChanged: (v) =>
                                    setState(() => _selectedGuideId = v),
                              ),
                            ],
                          );
                        },
                      ),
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
                      onPressed: () => context.go('/company/tours'),
                      child: const Text('İPTAL'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isCreating ? null : _save,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppConfig.accentOrange),
                      child: _isCreating
                          ? const CircularProgressIndicator(
                              color: Colors.white)
                          : const Text('TURU OLUŞTUR',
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
}
