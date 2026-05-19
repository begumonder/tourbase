import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/company_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/supabase_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, int> _stats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stats = await SupabaseService().getGlobalStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
    if (mounted) {
      context.read<CompanyProvider>().fetchCompanies();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConfig.paddingLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('super_admin.overview'.tr(),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),

          // Stat Cards
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _StatCard(
                  title: 'super_admin.total_tickets'.tr(),
                  value: _stats['tickets'].toString(),
                  icon: Icons.confirmation_number,
                  color: AppConfig.primaryGreen,
                ),
                _StatCard(
                  title: 'super_admin.active_companies'.tr(),
                  value: _stats['companies'].toString(),
                  icon: Icons.business,
                  color: AppConfig.accentOrange,
                ),
                _StatCard(
                  title: 'super_admin.users'.tr(),
                  value: _stats['users'].toString(),
                  icon: Icons.people,
                  color: const Color(0xFF6366F1),
                ),
              ],
            ),

          const SizedBox(height: 32),

          // Top Companies table
          Text('super_admin.company_list'.tr(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Consumer<CompanyProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              return Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: provider.companies.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final c = provider.companies[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            c.isActive ? AppConfig.primaryGreen : Colors.grey,
                        child: Text(
                          c.name.substring(0, 1).toUpperCase(),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(c.name),
                      subtitle: Text(c.planType.toUpperCase()),
                      trailing: Chip(
                        label: Text(c.isActive ? 'super_admin.active'.tr() : 'super_admin.inactive'.tr()),
                        backgroundColor: c.isActive
                            ? AppConfig.successColor.withValues(alpha: 0.1)
                            : Colors.red.withValues(alpha: 0.1),
                        labelStyle: TextStyle(
                          color: c.isActive ? AppConfig.successColor : Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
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
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConfig.radiusSM),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: AppConfig.textLight)),
        ],
      ),
    );
  }
}