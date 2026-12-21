import 'package:flutter/material.dart';

import '../core/l10n/l10n_ext.dart';
import '../core/scaling/app_scale_tokens.dart';
import '../core/theme/app_colors.dart';
import '../features/chat/presentation/chat_screen.dart';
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

  void _openAiChat() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ChatScreen()),
    );
  }

  Widget _body() {
    return IndexedStack(
      index: _index,
      children: [
        HomeScreen(
          onOpenProfile: () => _select(3),
          onOpenDiary: () => _select(1),
        ),
        DiaryScreen(onOpenProfile: () => _select(3)),
        const PlanScreen(),
        const ProfileScreen(),
      ],
    );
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
                leading: Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 12),
                  child: _AiCenterButton(
                    size: 48,
                    tooltip: l10n.chatTitle,
                    onTap: _openAiChat,
                  ),
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.home_outlined, size: 25),
                    selectedIcon: const Icon(Icons.home_rounded, size: 25),
                    label: Text(l10n.navHome),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.menu_book_outlined, size: 25),
                    selectedIcon: const Icon(Icons.menu_book_rounded, size: 25),
                    label: Text(l10n.diaryTitle),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.event_note_outlined, size: 25),
                    selectedIcon:
                        const Icon(Icons.event_note_rounded, size: 25),
                    label: Text(l10n.planTitle),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.person_outline_rounded, size: 25),
                    selectedIcon: const Icon(Icons.person_rounded, size: 25),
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
        onOpenAi: _openAiChat,
      ),
    );
  }
}

class _B2cBottomBar extends StatelessWidget {
  const _B2cBottomBar({
    required this.index,
    required this.onSelected,
    required this.onOpenAi,
  });

  final int index;
  final ValueChanged<int> onSelected;
  final VoidCallback onOpenAi;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final iconSize = sc.s(25, min: 21, max: 29);
    final iconBoxHeight = sc.s(32, min: 28, max: 36);
    final labelLine = sc.lineHeight(12, 1.2);
    final topPad = sc.gap(6);
    final iconGap = sc.gap(3);
    final bottomPad = sc.gap(8);
    final rawBarHeight =
        topPad + iconBoxHeight + iconGap + labelLine + bottomPad;
    final viewportCap = MediaQuery.sizeOf(context).height * 0.14;
    final barHeight = rawBarHeight.clamp(60.0, viewportCap);
    final aiSize = sc.s(58, min: 50, max: 66);
    final protrusion = sc.s(12, min: 10, max: 15);
    final centerGap = (aiSize + sc.gap(14)).clamp(62.0, 86.0);
    final totalHeight = barHeight + protrusion + bottomInset;
    final aiCenterOffset = sc.gap(18);

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight + bottomInset,
            child: Container(
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(
                  top: BorderSide(
                    color: context.colors.outline.withValues(alpha: 0.6),
                    width: 1,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.colors.shadow.withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BarItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    label: l10n.navHome,
                    selected: index == 0,
                    iconSize: iconSize,
                    iconBoxHeight: iconBoxHeight,
                    onTap: () => onSelected(0),
                  ),
                  _BarItem(
                    icon: Icons.menu_book_outlined,
                    selectedIcon: Icons.menu_book_rounded,
                    label: l10n.diaryTitle,
                    selected: index == 1,
                    iconSize: iconSize,
                    iconBoxHeight: iconBoxHeight,
                    onTap: () => onSelected(1),
                  ),
                  SizedBox(width: centerGap),
                  _BarItem(
                    icon: Icons.event_note_outlined,
                    selectedIcon: Icons.event_note_rounded,
                    label: l10n.planTitle,
                    selected: index == 2,
                    iconSize: iconSize,
                    iconBoxHeight: iconBoxHeight,
                    onTap: () => onSelected(2),
                  ),
                  _BarItem(
                    icon: Icons.person_outline_rounded,
                    selectedIcon: Icons.person_rounded,
                    label: l10n.profileTitle,
                    selected: index == 3,
                    iconSize: iconSize,
                    iconBoxHeight: iconBoxHeight,
                    onTap: () => onSelected(3),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: bottomInset + barHeight - aiCenterOffset - aiSize / 2,
            child: _AiCenterButton(
              size: aiSize,
              tooltip: l10n.chatTitle,
              onTap: onOpenAi,
            ),
          ),
        ],
      ),
    );
  }
}

class _AiCenterButton extends StatelessWidget {
  const _AiCenterButton({
    required this.size,
    required this.tooltip,
    required this.onTap,
  });

  final double size;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sc = context.sc;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Container(
          width: size,
          height: size,
          constraints: BoxConstraints(
            minWidth: sc.tap(48),
            minHeight: sc.tap(48),
          ),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [context.colors.secondary, context.colors.primary],
            ),
            border: Border.all(
              color: context.colors.surface,
              width: sc.stroke(3.5),
            ),
            boxShadow: [
              BoxShadow(
                color: context.colors.primary.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: sc.s(22, min: 18, max: 26),
                    color: context.colors.onPrimary,
                  ),
                  Text(
                    'AI',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: context.colors.onPrimary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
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
    required this.iconSize,
    required this.iconBoxHeight,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final double iconSize;
  final double iconBoxHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.primary : context.nutri.muted;
    final sc = context.sc;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sc.gap(2),
              vertical: sc.gap(4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: sc.s(48, min: 40, max: 54),
                  height: iconBoxHeight,
                  alignment: Alignment.center,
                  decoration: selected
                      ? BoxDecoration(
                          color: context.colors.primaryContainer,
                          borderRadius: BorderRadius.circular(sc.radius(16)),
                        )
                      : null,
                  child: Icon(
                    selected ? selectedIcon : icon,
                    size: iconSize,
                    color: color,
                  ),
                ),
                SizedBox(height: sc.gap(3)),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                        height: 1.2,
                      ),
                    ),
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
