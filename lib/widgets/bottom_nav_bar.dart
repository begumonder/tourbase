import 'package:flutter/material.dart';
import '../config/app_config.dart';

class BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTabChange;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabChange,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: onTabChange,
      backgroundColor: AppConfig.cardBackground,
      selectedItemColor: AppConfig.accentOrange,
      unselectedItemColor: AppConfig.textLight,
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.add_circle),
          label: 'Bilet Oluştur',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.list),
          label: 'Bilet Listesi',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.business),
          label: 'Firmalar',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings),
          label: 'Ayarlar',
        ),
      ],
    );
  }
}