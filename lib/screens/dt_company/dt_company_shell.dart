import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import 'package:easy_localization/easy_localization.dart';

class DtCompanyShell extends StatelessWidget {
  final Widget child;
  const DtCompanyShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 768;
          return Row(
            children: [
              if (isWide) _CompanySidebar(),
              Expanded(
                child: Column(
                  children: [
                    _CompanyTopBar(showDrawerIcon: !isWide),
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
          );
        },
      ),
      drawer: Drawer(child: _CompanySidebar()),
    );
  }
}

class _CompanySidebar extends StatelessWidget {
  static List<({IconData icon, String label, String route})> get _items => [
    (icon: Icons.list_alt, label: 'menu.online_tickets'.tr(), route: '/dt/tickets'),
    (icon: Icons.add_circle, label: 'menu.create_online_ticket'.tr(), route: '/dt/tickets/create'),
    (icon: Icons.receipt_long, label: 'menu.manual_ticket'.tr(), route: '/dt/tickets/manual'),
    (icon: Icons.directions_bus, label: 'menu.tours'.tr(), route: '/dt/tours'),
    (icon: Icons.account_balance_wallet, label: 'menu.reconciliation'.tr(), route: '/dt/reconciliation'),
    (icon: Icons.business_center, label: 'menu.agencies'.tr(), route: '/dt/agencies'),
    (icon: Icons.people, label: 'menu.employees'.tr(), route: '/dt/employees'),
    (icon: Icons.settings, label: 'menu.settings'.tr(), route: '/dt/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final auth = context.read<AuthProvider>();

    return Container(
      width: AppConfig.sidebarWidth,
      color: AppConfig.dtPrimary,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppConfig.paddingLG),
            child: Column(
              children: [
                const Icon(Icons.confirmation_number, color: Colors.white, size: 40),
                const SizedBox(height: 8),
                Text(
                  auth.currentUser?.companyName ?? 'menu.company_panel'.tr(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const Text(
                  'TourBase',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24),
          const SizedBox(height: 8),
          ..._items.map((item) {
            final isActive = location.startsWith(item.route) &&
                (item.route != '/dt/tickets' || location == '/dt/tickets');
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
                onTap: () {
                  if (Scaffold.of(context).isDrawerOpen) Navigator.pop(context);
                  context.go(item.route);
                },
              ),
            );
          }),
          const Spacer(),
          const Divider(color: Colors.white24),
          Padding(
            padding: const EdgeInsets.all(AppConfig.paddingMD),
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.white70),
              title: Text('menu.logout'.tr(), style: const TextStyle(color: Colors.white70)),
              onTap: () => context.read<AuthProvider>().signOut(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyTopBar extends StatelessWidget {
  final bool showDrawerIcon;
  const _CompanyTopBar({required this.showDrawerIcon});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final auth = context.read<AuthProvider>();

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: AppConfig.paddingLG),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: const Border(bottom: BorderSide(color: AppConfig.borderColor)),
      ),
      child: Row(
        children: [
          if (showDrawerIcon)
            IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          const Spacer(),
          IconButton(
            icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: theme.toggleTheme,
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppConfig.dtPrimary,
            child: Text(
              (auth.currentUser?.email ?? 'U').substring(0, 1).toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}




