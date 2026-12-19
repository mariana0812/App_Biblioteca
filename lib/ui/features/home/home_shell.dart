import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../library/views/library_screen.dart';
import '../settings/views/settings_screen.dart';
import 'desktop_shell.dart';

/// En ventanas anchas (escritorio) usa el menú lateral; en el celular, la
/// barra inferior Biblioteca / Añadir / Config.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0; // 0 = Biblioteca, 1 = Config

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1000) return const DesktopShell();
        return Scaffold(
          body: IndexedStack(
            index: _tab,
            children: const [LibraryScreen(), SettingsScreen()],
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: AppColors.card,
            indicatorColor: const Color(0xFFF6E1D8),
            height: 70,
            selectedIndex: _tab == 0 ? 0 : 2,
            onDestinationSelected: (i) {
              if (i == 1) {
                openAddBooks(context);
              } else {
                setState(() => _tab = i == 0 ? 0 : 1);
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.auto_stories_outlined),
                selectedIcon: Icon(Icons.auto_stories, color: AppColors.accent),
                label: 'Biblioteca',
              ),
              NavigationDestination(
                icon: Icon(Icons.add_circle_outline),
                label: 'Añadir',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune),
                selectedIcon: Icon(Icons.tune, color: AppColors.accent),
                label: 'Config',
              ),
            ],
          ),
        );
      },
    );
  }
}
