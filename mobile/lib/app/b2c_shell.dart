import 'package:flutter/material.dart';

import '../core/l10n/l10n_ext.dart';
import '../core/theme/app_colors.dart';
import '../features/diary/presentation/diary_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/plan/presentation/plan_screen.dart';
import '../features/profile/presentation/profile_screen.dart';

class B2cShell extends StatefulWidget {
  const B2cShell({super.key});

  @override
  State<B2cShell> createState() => _B2cShellState();
}

class _B2cShellState extends State<B2cShell> {
  int _index = 0;

  void _select(int index) {
    setState(() => _index = index);
  }

  Widget _body() {
    return switch (_index) {
      0 => HomeScreen(
          onOpenPlan: () => _select(2),
          onOpenProfile: () => _select(3),
          onOpenDiary: () => _select(1),
        ),
      1 => const DiaryScreen(),
      2 => const PlanScreen(),
      _ => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final expanded = MediaQuery.sizeOf(context).width >= 600;
    if (expanded) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _select,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home_rounded),
                    label: Text(l10n.navHome),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.restaurant_menu_outlined),
                    selectedIcon: const Icon(Icons.restaurant_menu_rounded),
                    label: Text(l10n.diaryTitle),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.auto_awesome_outlined),
                    selectedIcon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(l10n.planTitle),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.person_outline_rounded),
                    selectedIcon: const Icon(Icons.person_rounded),
                    label: Text(l10n.profileTitle),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: _body()),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: _body(),
      bottomNavigationBar: _B2cBottomBar(
        index: _index,
        onSelected: _select,
      ),
    );
  }
}

class _B2cBottomBar extends StatelessWidget {
  const _B2cBottomBar({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppPalette.surface,
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Color(0xFFE3EBE5)),
            ),
          ),
          child: Row(
            children: [
              _BarItem(
                icon: Icons.home_outlined,
                label: l10n.navHome,
                selected: index == 0,
                onTap: () => onSelected(0),
              ),
              _BarItem(
                icon: Icons.list_alt_rounded,
                label: l10n.diaryTitle,
                selected: index == 1,
                onTap: () => onSelected(1),
              ),
              _BarItem(
                icon: Icons.auto_awesome_outlined,
                label: l10n.planTitle,
                selected: index == 2,
                onTap: () => onSelected(2),
              ),
              _BarItem(
                icon: Icons.person_outline_rounded,
                label: l10n.profileTitle,
                selected: index == 3,
                onTap: () => onSelected(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppPalette.primary : AppPalette.onSurfaceMuted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: selected
                      ? BoxDecoration(
                          color: AppPalette.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        )
                      : null,
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
