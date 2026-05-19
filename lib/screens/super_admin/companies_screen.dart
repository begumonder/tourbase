import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:data_table_2/data_table_2.dart';
import '../../config/app_config.dart';
import '../../providers/company_provider.dart';
import '../../models/company_model.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/supabase_service.dart';

class CompaniesScreen extends StatefulWidget {
  const CompaniesScreen({super.key});

  @override
  State<CompaniesScreen> createState() => _CompaniesScreenState();
}

class _CompaniesScreenState extends State<CompaniesScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CompanyProvider>().fetchCompanies();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConfig.paddingLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + Buton
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('super_admin.management'.tr(),
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => _showCompanyDialog(context),
                icon: const Icon(Icons.add),
                label: Text('super_admin.add_new'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Arama
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'super_admin.search'.tr(),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
          ),
          const SizedBox(height: 16),

          // Tablo
          Expanded(
            child: Consumer<CompanyProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            color: AppConfig.errorColor, size: 48),
                        const SizedBox(height: 8),
                        Text(provider.error!),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: provider.fetchCompanies,
                          child: Text('super_admin.retry'.tr()),
                        ),
                      ],
                    ),
                  );
                }

                final filtered = provider.companies
                    .where((c) => c.name.toLowerCase().contains(_searchQuery))
                    .toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.business_outlined,
                            size: 64,
                            color: AppConfig.textLight.withOpacity(0.4)),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'super_admin.no_companies'.tr()
                              : 'super_admin.no_companies_found'.tr(),
                          style: const TextStyle(color: AppConfig.textLight),
                        ),
                        if (_searchQuery.isEmpty) ...[
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showCompanyDialog(context),
                            icon: const Icon(Icons.add),
                            label: Text('super_admin.add_first'.tr()),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return Card(
                  child: DataTable2(
                    columnSpacing: 12,
                    horizontalMargin: 16,
                    minWidth: 900,
                    headingRowColor: WidgetStateProperty.all(
                      AppConfig.primaryGreen.withOpacity(0.05),
                    ),
                    headingTextStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppConfig.textDark,
                    ),
                    columns: [
                      DataColumn2(
                          label: Text('super_admin.company_name'.tr()),
                          size: ColumnSize.L),
                      DataColumn2(
                          label: Text('super_admin.plan'.tr()),
                          size: ColumnSize.S),
                      DataColumn2(
                          label: Text('super_admin.status'.tr()),
                          size: ColumnSize.S),
                      DataColumn2(
                          label: Text('super_admin.ticket_count'.tr()),
                          size: ColumnSize.S),
                      DataColumn2(
                          label: Text('super_admin.user_count'.tr()),
                          size: ColumnSize.S),
                      DataColumn2(
                          label: Text('super_admin.subscription_end'.tr()),
                          size: ColumnSize.M),
                      DataColumn2(
                          label: Text('super_admin.actions'.tr()),
                          size: ColumnSize.M),
                    ],
                    rows: filtered.map((company) {
                      return DataRow2(
                        onTap: () => _showCompanyDetail(context, company),
                        cells: [
                          DataCell(
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: company.isActive
                                      ? AppConfig.primaryGreen
                                      : Colors.grey,
                                  child: Text(
                                    company.name.isNotEmpty
                                        ? company.name
                                            .substring(0, 1)
                                            .toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    company.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(_PlanBadge(plan: company.planType)),
                          DataCell(_StatusBadge(isActive: company.isActive)),
                          DataCell(Text(
                            company.ticketCount?.toString() ?? '—',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          )),
                          DataCell(Text(
                            company.staffCount?.toString() ?? '—',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          )),
                          DataCell(
                            company.subscriptionEndDate != null
                                ? _SubscriptionBadge(
                                    date: company.subscriptionEndDate!)
                                : const Text('—',
                                    style:
                                        TextStyle(color: AppConfig.textLight)),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Kullanıcı Ekle
                                IconButton(
                                  icon: const Icon(Icons.person_add, size: 18),
                                  onPressed: () =>
                                      _showAddUserDialog(context, company),
                                  color: const Color(0xFF6366F1),
                                  tooltip: 'super_admin.add_user'.tr(),
                                ),
                                // Düzenle
                                IconButton(
                                  icon: const Icon(Icons.edit, size: 18),
                                  onPressed: () => _showCompanyDialog(context,
                                      company: company),
                                  color: AppConfig.primaryGreen,
                                  tooltip: 'super_admin.edit'.tr(),
                                ),
                                // Aktif/Pasif
                                IconButton(
                                  icon: Icon(
                                    company.isActive
                                        ? Icons.pause_circle
                                        : Icons.play_circle,
                                    size: 18,
                                  ),
                                  onPressed: () => provider.toggleCompanyStatus(
                                      company.id, company.status),
                                  color: company.isActive
                                      ? AppConfig.warningColor
                                      : AppConfig.successColor,
                                  tooltip: company.isActive
                                      ? 'super_admin.suspend'.tr()
                                      : 'super_admin.activate'.tr(),
                                ),
                                // Sil
                                IconButton(
                                  icon: const Icon(Icons.delete, size: 18),
                                  onPressed: () => _confirmDelete(
                                      context, company, provider),
                                  color: AppConfig.errorColor,
                                  tooltip: 'super_admin.delete'.tr(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Firma Ekle / Düzenle Dialog ──────────────────────────────────────────
  void _showCompanyDialog(BuildContext context, {Company? company}) {
    final nameCtrl = TextEditingController(text: company?.name);
    String selectedPlan = 'basic';
    if (company?.planType != null) {
      final p = company!.planType.toLowerCase();
      if (['basic', 'pro', 'enterprise'].contains(p)) selectedPlan = p;
    }
    DateTime? subEndDate = company?.subscriptionEndDate;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (stateCtx, setDialogState) => AlertDialog(
          title: Text(company == null
              ? 'super_admin.add_new'.tr()
              : 'super_admin.edit_company'.tr()),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'super_admin.company_name_req'.tr(),
                    prefixIcon: const Icon(Icons.business),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedPlan,
                  decoration: InputDecoration(
                    labelText: 'super_admin.plan'.tr(),
                    prefixIcon: const Icon(Icons.star),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'basic', child: Text('Basic')),
                    DropdownMenuItem(value: 'pro', child: Text('Pro')),
                    DropdownMenuItem(
                        value: 'enterprise', child: Text('Enterprise')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedPlan = v!),
                ),
                const SizedBox(height: 16),
                // Abonelik Tarihi
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: stateCtx,
                      initialDate: subEndDate ??
                          DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setDialogState(() => subEndDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'super_admin.sub_end_date'.tr(),
                      prefixIcon: const Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      subEndDate != null
                          ? '${subEndDate!.day.toString().padLeft(2, '0')}.${subEndDate!.month.toString().padLeft(2, '0')}.${subEndDate!.year}'
                          : 'super_admin.select_date'.tr(),
                      style: TextStyle(
                        color: subEndDate != null
                            ? AppConfig.textDark
                            : AppConfig.textLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(stateCtx),
              child: Text('super_admin.cancel'.tr()),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('super_admin.company_name_empty'.tr())),
                  );
                  return;
                }
                final provider = context.read<CompanyProvider>();
                try {
                  if (company == null) {
                    await provider.createCompany(
                      name: nameCtrl.text.trim(),
                      planType: selectedPlan,
                      subscriptionEndDate: subEndDate,
                    );
                  } else {
                    await provider.updateCompany(
                      company.id,
                      name: nameCtrl.text.trim(),
                      planType: selectedPlan,
                      subscriptionEndDate: subEndDate,
                    );
                  }
                  if (stateCtx.mounted) Navigator.pop(stateCtx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(company == null
                            ? 'super_admin.company_added'.tr()
                            : 'super_admin.company_updated'.tr()),
                        backgroundColor: AppConfig.successColor,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${'super_admin.error'.tr()} $e')),
                    );
                  }
                }
              },
              child: Text('super_admin.save'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  // ── Kullanıcı Ekle Dialog ─────────────────────────────────────────────────
  void _showAddUserDialog(BuildContext context, Company company) {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'staff';
    bool obscure = true;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (stateCtx, setDialogState) => AlertDialog(
          title: Text('${company.name} — Kullanıcı Ekle'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'super_admin.email_req'.tr(),
                    prefixIcon: const Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'super_admin.password_req'.tr(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscure ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(
                    labelText: 'super_admin.role'.tr(),
                    prefixIcon: const Icon(Icons.badge),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'company_admin',
                        child: Text('super_admin.admin'.tr())),
                    DropdownMenuItem(
                        value: 'staff', child: Text('super_admin.staff'.tr())),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRole = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(stateCtx),
              child: Text('super_admin.cancel'.tr()),
            ),
            ElevatedButton(
              onPressed: () async {
                if (emailCtrl.text.trim().isEmpty ||
                    passCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('super_admin.email_pass_req'.tr())),
                  );
                  return;
                }
                try {
                  await SupabaseService().createCompanyUser(
                    email: emailCtrl.text.trim(),
                    password: passCtrl.text.trim(),
                    companyId: company.id,
                    role: selectedRole,
                  );
                  if (stateCtx.mounted) Navigator.pop(stateCtx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('super_admin.user_created'.tr()),
                        backgroundColor: AppConfig.successColor,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('${'super_admin.error'.tr()}: $e')),
                    );
                  }
                }
              },
              child: Text('super_admin.create_user'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  // ── Firma Detay ───────────────────────────────────────────────────────────
  void _showCompanyDetail(BuildContext context, Company company) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(company.name),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailRow(
                  label: 'super_admin.plan'.tr(),
                  value: company.planType.toUpperCase()),
              _DetailRow(
                  label: 'super_admin.status'.tr(),
                  value: company.isActive
                      ? 'super_admin.active'.tr()
                      : 'super_admin.inactive'.tr()),
              _DetailRow(
                  label: 'super_admin.ticket_count'.tr(),
                  value: company.ticketCount?.toString() ?? '—'),
              _DetailRow(
                  label: 'super_admin.user_count'.tr(),
                  value: company.staffCount?.toString() ?? '—'),
              _DetailRow(
                label: 'super_admin.subscription_end'.tr(),
                value: company.subscriptionEndDate != null
                    ? '${company.subscriptionEndDate!.day.toString().padLeft(2, '0')}.${company.subscriptionEndDate!.month.toString().padLeft(2, '0')}.${company.subscriptionEndDate!.year}'
                    : 'super_admin.not_specified'.tr(),
              ),
              if (company.createdAt != null)
                _DetailRow(
                  label: 'super_admin.reg_date'.tr(),
                  value:
                      '${company.createdAt!.day.toString().padLeft(2, '0')}.${company.createdAt!.month.toString().padLeft(2, '0')}.${company.createdAt!.year}',
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('super_admin.close'.tr()),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _showCompanyDialog(context, company: company);
            },
            icon: const Icon(Icons.edit, size: 16),
            label: Text('super_admin.edit'.tr()),
          ),
        ],
      ),
    );
  }

  // ── Silme Onayı ───────────────────────────────────────────────────────────
  void _confirmDelete(
      BuildContext context, Company company, CompanyProvider provider) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('super_admin.delete_company'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('super_admin.delete_confirm'
                .tr(namedArgs: {'name': company.name})),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppConfig.errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: AppConfig.errorColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning,
                      color: AppConfig.errorColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'super_admin.delete_warning'.tr(),
                      style: const TextStyle(
                          color: AppConfig.errorColor, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text('super_admin.cancel'.tr())),
          ElevatedButton(
            onPressed: () async {
              await provider.deleteCompany(company.id);
              if (dialogCtx.mounted) Navigator.pop(dialogCtx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('"${company.name}" silindi'),
                    backgroundColor: AppConfig.errorColor,
                  ),
                );
              }
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppConfig.errorColor),
            child: Text('super_admin.yes_delete'.tr()),
          ),
        ],
      ),
    );
  }
}

// ── Yardımcı Widget'lar ───────────────────────────────────────────────────────

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style:
                    const TextStyle(color: AppConfig.textLight, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _PlanBadge extends StatelessWidget {
  final String plan;
  const _PlanBadge({required this.plan});

  @override
  Widget build(BuildContext context) {
    final colors = {
      'basic': Colors.grey,
      'pro': AppConfig.primaryGreen,
      'enterprise': AppConfig.accentOrange,
    };
    final color = colors[plan] ?? Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        plan.toUpperCase(),
        style:
            TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive
            ? AppConfig.successColor.withOpacity(0.1)
            : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isActive
              ? AppConfig.successColor.withOpacity(0.3)
              : Colors.red.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isActive ? AppConfig.successColor : Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            isActive ? 'super_admin.active'.tr() : 'super_admin.inactive'.tr(),
            style: TextStyle(
              color: isActive ? AppConfig.successColor : Colors.red,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionBadge extends StatelessWidget {
  final DateTime date;
  const _SubscriptionBadge({required this.date});

  @override
  Widget build(BuildContext context) {
    final daysLeft = date.difference(DateTime.now()).inDays;
    final isExpired = daysLeft < 0;
    final isWarning = daysLeft >= 0 && daysLeft <= 7;

    Color color;
    if (isExpired) {
      color = AppConfig.errorColor;
    } else if (isWarning) {
      color = AppConfig.warningColor;
    } else {
      color = AppConfig.successColor;
    }

    final dateStr =
        '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

    return Tooltip(
      message: isExpired
          ? 'super_admin.sub_ended'.tr()
          : 'super_admin.days_left'
              .tr(namedArgs: {'days': daysLeft.toString()}),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(
          isExpired ? '⚠ $dateStr' : dateStr,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
