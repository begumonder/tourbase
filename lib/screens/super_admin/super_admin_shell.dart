import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../providers/theme_provider.dart';

class SuperAdminShell extends StatelessWidget {
  final Widget child;
  const SuperAdminShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          _SuperAdminSidebar(),
          Expanded(
            child: Column(
              children: [
                _TopBar(),
                Expanded(
                  child: Container(
                    color: AppConfig.backgroundColor,
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuperAdminSidebar extends StatelessWidget {
  List<({IconData icon, String label, String route})> get _items => [
        (
          icon: Icons.dashboard,
          label: 'super_admin.dashboard'.tr(),
          route: '/admin/dashboard'
        ),
        (
          icon: Icons.business,
          label: 'super_admin.companies'.tr(),
          route: '/admin/companies'
        ),
        (
          icon: Icons.people,
          label: 'super_admin.users'.tr(),
          route: '/admin/users'
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    return Container(
      width: AppConfig.sidebarWidth,
      color: AppConfig.primaryGreen,
      child: Column(
        children: [
          // Logo
          Container(
            padding: const EdgeInsets.all(AppConfig.paddingLG),
            child: Column(
              children: [
                const Icon(Icons.admin_panel_settings,
                    color: Colors.white, size: 40),
                const SizedBox(height: 8),
                Text(
                  'super_admin.title'.tr(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'TourBase',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24),
          const SizedBox(height: 8),

          // Nav items
          ..._items.map((item) {
            final isActive = location == item.route;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: ListTile(
                leading: Icon(item.icon,
                    color: isActive ? AppConfig.accentOrange : Colors.white70),
                title: Text(
                  item.label,
                  style: TextStyle(
                    color: isActive ? Colors.white : Colors.white70,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                selected: isActive,
                selectedTileColor: Colors.white10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConfig.radiusSM),
                ),
                onTap: () => context.go(item.route),
              ),
            );
          }),

          const Spacer(),
          const Divider(color: Colors.white24),

          // Logout
          Padding(
            padding: const EdgeInsets.all(AppConfig.paddingMD),
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.white70),
              title: Text('settings.logout'.tr(),
                  style: const TextStyle(color: Colors.white70)),
              onTap: () => context.read<AuthProvider>().signOut(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final email = auth.currentUser?.email ?? '';

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: AppConfig.paddingLG),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: const Border(bottom: BorderSide(color: AppConfig.borderColor)),
      ),
      child: Row(
        children: [
          const Spacer(),
          IconButton(
            icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: theme.toggleTheme,
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppConfig.primaryGreen,
            child: Text(
              email.isNotEmpty ? email.substring(0, 1).toUpperCase() : 'A',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          Text(email),
        ],
      ),
    );
  }
}
