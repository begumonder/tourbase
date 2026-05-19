import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/dt/dt_agency_provider.dart';
import '../../providers/auth_provider.dart';

class AgenciesScreen extends StatefulWidget {
  const AgenciesScreen({super.key});

  @override
  State<AgenciesScreen> createState() => _AgenciesScreenState();
}

class _AgenciesScreenState extends State<AgenciesScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DtAgencyProvider>().fetchAgencies();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAgencyDialog(BuildContext context, {int? id, String? initialName, bool? isActive}) {
    final nameCtrl = TextEditingController(text: initialName);
    bool _isActive = isActive ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(id == null ? 'Yeni Acenta Ekle' : 'Acentayı Düzenle'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Acenta / Otel Adı *',
                    prefixIcon: Icon(Icons.business_center),
                  ),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Aktif mi?'),
                  value: _isActive,
                  onChanged: (v) => setDialogState(() => _isActive = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Firma adı boş olamaz')),
                  );
                  return;
                }
                
                final provider = context.read<DtAgencyProvider>();
                final auth = context.read<AuthProvider>();
                final companyId = auth.currentUser?.companyId;

                if (companyId == null || companyId == 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Hata: Mevcut kullanıcının bağlı olduğu bir firma yok (Sadece Firma Yöneticileri ekleyebilir).'), backgroundColor: AppConfig.errorColor),
                  );
                  return;
                }

                try {
                  if (id == null) {
                    await provider.createAgency(nameCtrl.text.trim(), companyId);
                  } else {
                    await provider.updateAgency(id, name: nameCtrl.text.trim(), isActive: _isActive);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(id == null ? 'Firma eklendi' : 'Firma güncellendi'),
                        backgroundColor: AppConfig.successColor,
                      ),
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Hata: $e'), backgroundColor: AppConfig.errorColor),
                    );
                  }
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, int id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Firmayı Sil'),
        content: Text('"$name" firmasını silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await context.read<DtAgencyProvider>().deleteAgency(id);
                if (ctx.mounted) Navigator.pop(ctx);
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('"$name" silindi'), backgroundColor: AppConfig.errorColor),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Hata: Biletlerle ilişkili olduğu için silinemeyebilir.'), backgroundColor: AppConfig.errorColor),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConfig.errorColor),
            child: const Text('Evet, Sil'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConfig.paddingLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Çalışılan Firmalar (Alt Acentalar)',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => _showAgencyDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Yeni Ekle'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Acenta ara...',
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Consumer<DtAgencyProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final filtered = provider.agencies
                    .where((a) => a.name.toLowerCase().contains(_searchQuery))
                    .toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('Herhangi bir firma bulunamadı.'));
                }

                return Card(
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final agency = filtered[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: agency.isActive ? AppConfig.dtPrimary.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
                          child: Icon(Icons.business, color: agency.isActive ? AppConfig.dtPrimary : Colors.grey),
                        ),
                        title: Text(agency.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(agency.isActive ? 'Aktif' : 'Pasif', style: TextStyle(color: agency.isActive ? AppConfig.dtPrimary : Colors.grey)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: AppConfig.accentOrange),
                              onPressed: () => _showAgencyDialog(context, id: agency.id, initialName: agency.name, isActive: agency.isActive),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: AppConfig.errorColor),
                              onPressed: () => _confirmDelete(context, agency.id, agency.name),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}




