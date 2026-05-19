import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import 'package:easy_localization/easy_localization.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final theme = context.watch<ThemeProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConfig.paddingLG),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('settings.title'.tr(),
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),

              // Profile card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('settings.account_info'.tr(),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _InfoRow(
                          label: 'settings.email'.tr(),
                          value: auth.currentUser?.email ?? ''),
                      _InfoRow(
                          label: 'settings.company'.tr(),
                          value: auth.currentUser?.companyName ?? '-'),
                      _InfoRow(
                          label: 'settings.role'.tr(),
                          value: auth.currentUser?.role == UserRole.companyAdmin
                              ? 'settings.role_admin'.tr()
                              : 'settings.role_staff'.tr()),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Theme card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('settings.dark_mode'.tr(),
                              style: const TextStyle(fontSize: 16)),
                          Switch(
                            value: theme.isDark,
                            onChanged: (_) => theme.toggleTheme(),
                            activeThumbColor: AppConfig.dtPrimary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('settings.language'.tr(),
                              style: const TextStyle(fontSize: 16)),
                          DropdownButton<String>(
                            value: context.locale.languageCode,
                            items: const [
                              DropdownMenuItem(
                                  value: 'tr', child: Text('Türkçe')),
                              DropdownMenuItem(
                                  value: 'en', child: Text('English')),
                              DropdownMenuItem(
                                  value: 'ru', child: Text('Русский')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                context.setLocale(Locale(val));
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // API info card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConfig.paddingLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('settings.system_info'.tr(),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _InfoRow(
                          label: 'Supabase URL', value: AppConfig.supabaseUrl),
                      const _InfoRow(label: 'Supabase Key', value: '********'),
                      const _InfoRow(label: 'Groq AI Key', value: '********'),
                      _InfoRow(label: 'settings.version'.tr(), value: '2.0.0'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => auth.signOut(),
                  icon: const Icon(Icons.logout, color: AppConfig.errorColor),
                  label: Text('settings.logout'.tr(),
                      style: const TextStyle(color: AppConfig.errorColor)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppConfig.errorColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label,
                style:
                    const TextStyle(color: AppConfig.textLight, fontSize: 13)),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
