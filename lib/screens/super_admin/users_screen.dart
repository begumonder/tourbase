import '../../services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/app_config.dart';
import '../../providers/company_provider.dart';
import 'package:easy_localization/easy_localization.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      final response = await _client
          .from('profiles')
          .select('*, companies(name)')
          .order('email');
      setState(() => _users = List<Map<String, dynamic>>.from(response));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${'super_admin.error'.tr()} $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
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
              Text('super_admin.user_management'.tr(),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => _showCreateUserDialog(context),
                icon: const Icon(Icons.person_add),
                label: Text('super_admin.new_user'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Expanded(
              child: Card(
                child: ListView.separated(
                  itemCount: _users.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final u = _users[i];
                    final role = u['role']?.toString() ?? '';
                    final company = u['companies']?['name']?.toString() ?? '—';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            _roleColor(role).withValues(alpha: 0.1),
                        child: Text(
                          (u['email']?.toString() ?? 'U')
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(color: _roleColor(role)),
                        ),
                      ),
                      title: Text(u['email']?.toString() ?? ''),
                      subtitle: Text('$company · ${_roleLabel(role)}'),
                      trailing: Chip(
                        label: Text(_roleLabel(role)),
                        backgroundColor:
                            _roleColor(role).withValues(alpha: 0.1),
                        labelStyle:
                            TextStyle(color: _roleColor(role), fontSize: 11),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'super_admin':
        return AppConfig.errorColor;
      case 'company_admin':
        return AppConfig.primaryGreen;
      case 'staff':
        return AppConfig.accentOrange;
      default:
        return Colors.grey;
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'super_admin':
        return 'Super Admin';
      case 'company_admin':
        return 'super_admin.admin'.tr();
      case 'staff':
        return 'super_admin.staff'.tr();
      default:
        return role;
    }
  }

  void _showCreateUserDialog(BuildContext context) {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'staff';
    int? selectedCompanyId;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('super_admin.create_new_user'.tr()),
        content: StatefulBuilder(
          builder: (context, setDialogState) => SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(labelText: 'super_admin.email_req'.tr()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: 'super_admin.password_req'.tr()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(labelText: 'super_admin.role'.tr()),
                  items: [
                    DropdownMenuItem(
                        value: 'company_admin',
                        child: Text('super_admin.admin'.tr())),
                    DropdownMenuItem(value: 'staff', child: Text('super_admin.staff'.tr())),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRole = v!),
                ),
                const SizedBox(height: 12),
                Consumer<CompanyProvider>(
                  builder: (context, cp, _) {
                    if (cp.companies.isEmpty) {
                      cp.fetchCompanies();
                      return const SizedBox.shrink();
                    }
                    return DropdownButtonFormField<int>(
                      decoration: InputDecoration(labelText: 'super_admin.select_company'.tr()),
                      value: selectedCompanyId,
                      items: cp.companies
                          .map((c) => DropdownMenuItem(
                              value: c.id, child: Text(c.name)))
                          .toList(),
                      onChanged: (v) =>
                          setDialogState(() => selectedCompanyId = v),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text('super_admin.cancel'.tr())),
          ElevatedButton(
            onPressed: () async {
              if (emailCtrl.text.trim().isEmpty ||
                  passCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('super_admin.email_pass_req'.tr())),
                );
                return;
              }
              if (selectedCompanyId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('super_admin.please_select_company'.tr())),
                );
                return;
              }

              try {
                // Supabase service üzerinden RPC çağırılıyor
                await SupabaseService().createCompanyUser(
                  email: emailCtrl.text.trim(),
                  password: passCtrl.text.trim(),
                  companyId: selectedCompanyId!,
                  role: selectedRole,
                );

                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('super_admin.user_created_success'.tr()),
                        backgroundColor: AppConfig.successColor),
                  );
                  _loadUsers(); // Listeyi güncelle
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('${'super_admin.error'.tr()} $e'),
                        backgroundColor: AppConfig.errorColor),
                  );
                }
              }
            },
            child: Text('super_admin.create'.tr()),
          ),
        ],
      ),
    );
  }
}
