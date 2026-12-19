import 'package:flutter/material.dart';

import '../core/l10n/l10n_ext.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../features/diary/presentation/diary_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/photo/presentation/photo_capture_screen.dart';
import '../features/plan/presentation/plan_screen.dart';
import '../features/profile/presentation/profile_screen.dart';

class B2cShell extends StatefulWidget {
  const B2cShell({super.key});

  @override
  State<B2cShell> createState() => _B2cShellState();
}

class _B2cShellState extends State<B2cShell> {
  int _index = 0;

  Future<void> _openPhoto() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PhotoCaptureScreen(date: dateOnly(DateTime.now())),
      ),
    );
    if (saved == true && mounted) {
      setState(() => _index = 1);
    }
  }

  void _select(int index) {
    if (index == 2) {
      _openPhoto();
      return;
    }
    setState(() => _index = index);
  }

  Widget _body() {
    return switch (_index) {
      0 => HomeScreen(
          onOpenPlan: () => setState(() => _index = 3),
          onOpenProfile: () => setState(() => _index = 4),
        ),
      1 => const DiaryScreen(),
      3 => const PlanScreen(),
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
                selectedIndex: _index == 0
                    ? 0
                    : _index == 1
                        ? 1
                        : _index == 3
                            ? 2
                            : 3,
                onDestinationSelected: (index) {
                  const targets = [0, 1, 3, 4];
                  _select(targets[index]);
                },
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
                    icon: _PhotoActionIcon(
                      tooltip: l10n.photoAi,
                      onTap: _openPhoto,
                    ),
                    label: Text(l10n.photoAi),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.calendar_month_outlined),
                    selectedIcon: const Icon(Icons.calendar_month_rounded),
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

class _PhotoActionIcon extends StatelessWidget {
  const _PhotoActionIcon({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: context.colors.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.photo_camera_rounded,
            color: context.colors.onPrimary,
            size: 22,
          ),
        ),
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
      elevation: 10,
      color: context.colors.surface,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              _BarItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: l10n.navHome,
                selected: index == 0,
                onTap: () => onSelected(0),
              ),
              _BarItem(
                icon: Icons.restaurant_menu_outlined,
                selectedIcon: Icons.restaurant_menu_rounded,
                label: l10n.diaryTitle,
                selected: index == 1,
                onTap: () => onSelected(1),
              ),
              _BarItem(
                icon: Icons.photo_camera_rounded,
                selectedIcon: Icons.photo_camera_rounded,
                label: l10n.photoAi,
                selected: false,
                center: true,
                onTap: () => onSelected(2),
              ),
              _BarItem(
                icon: Icons.calendar_month_outlined,
                selectedIcon: Icons.calendar_month_rounded,
                label: l10n.planTitle,
                selected: index == 3,
                onTap: () => onSelected(3),
              ),
              _BarItem(
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: l10n.profileTitle,
                selected: index == 4,
                onTap: () => onSelected(4),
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
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.center = false,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.primary : context.nutri.muted;
    final child = InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (center)
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: context.colors.onPrimary,
                  size: 22,
                  semanticLabel: label,
                ),
              )
            else
              Icon(selected ? selectedIcon : icon, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: center ? context.colors.primary : color,
                    fontWeight: selected || center
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: child,
      ),
    );
  }
}
