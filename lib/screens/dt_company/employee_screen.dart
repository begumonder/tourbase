import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/employee_model.dart';
import '../../providers/dt/dt_employee_provider.dart';
import '../../providers/auth_provider.dart';

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({super.key});

  @override
  State<EmployeeScreen> createState() => _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DtEmployeeProvider>().fetchEmployees();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DtEmployeeProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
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
                  const Text('Çalışanlar',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  ElevatedButton.icon(
                    onPressed: () => _showAddDialog(context),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Çalışan Ekle'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppConfig.dtPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Åoförler
              _buildSection(
                context,
                title: 'ğŸš Åoförler',
                employees: provider.drivers,
                provider: provider,
              ),
              const SizedBox(height: 24),

              // Rehberler
              _buildSection(
                context,
                title: 'ğŸ—£ï¸ Rehberler',
                employees: provider.guides,
                provider: provider,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSection(BuildContext context,
      {required String title,
      required List<Employee> employees,
      required DtEmployeeProvider provider}) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConfig.radiusMD),
        side: const BorderSide(color: AppConfig.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConfig.paddingLG),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (employees.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Henüz çalışan eklenmemiş.',
                    style: TextStyle(color: AppConfig.textLight)),
              )
            else
              ...employees.map((e) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppConfig.dtPrimary,
                      child: Text(e.name.isNotEmpty ? e.name[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(e.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(e.phone.isNotEmpty ? e.phone : 'Telefon yok'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!e.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppConfig.warningColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('Pasif',
                                style: TextStyle(
                                    color: AppConfig.warningColor,
                                    fontSize: 11)),
                          ),
                        IconButton(
                          icon: const Icon(Icons.edit,
                              color: AppConfig.dtPrimary, size: 20),
                          onPressed: () => _showEditDialog(context, e),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete,
                              color: AppConfig.warningColor, size: 20),
                          onPressed: () => _confirmDelete(context, e, provider),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedRole = 'driver';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Yeni Çalışan Ekle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Telefon',
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Rol',
                  prefixIcon: Icon(Icons.work),
                ),
                items: const [
                  DropdownMenuItem(value: 'driver', child: Text('Åoför')),
                  DropdownMenuItem(value: 'guide', child: Text('Rehber')),
                ],
                onChanged: (v) => setS(() => selectedRole = v ?? 'driver'),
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
                if (nameCtrl.text.trim().isEmpty) return;
                try {
                  final auth = context.read<AuthProvider>();
                  await context.read<DtEmployeeProvider>().addEmployee(Employee(
                        id: 0,
                        companyId: auth.currentUser?.companyId ?? 0,
                        name: nameCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        role: selectedRole,
                      ));
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('Hata: $e')));
                  }
                }
              },
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, Employee employee) {
    final nameCtrl = TextEditingController(text: employee.name);
    final phoneCtrl = TextEditingController(text: employee.phone);
    String selectedRole = employee.role;
    bool isActive = employee.isActive;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Düzenle – ${employee.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Telefon',
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Rol',
                  prefixIcon: Icon(Icons.work),
                ),
                items: const [
                  DropdownMenuItem(value: 'driver', child: Text('Åoför')),
                  DropdownMenuItem(value: 'guide', child: Text('Rehber')),
                ],
                onChanged: (v) => setS(() => selectedRole = v ?? 'driver'),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Aktif'),
                value: isActive,
                onChanged: (v) => setS(() => isActive = v),
                activeColor: AppConfig.dtPrimary,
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
                final updated = employee.copyWith(
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  role: selectedRole,
                  isActive: isActive,
                );
                await context.read<DtEmployeeProvider>().updateEmployee(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, Employee employee, DtEmployeeProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Çalışanı Sil'),
        content: Text('${employee.name} silinecek. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppConfig.warningColor),
            onPressed: () async {
              await provider.deleteEmployee(employee.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }
}




