import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/connectivity_service.dart';
import '../services/sync_service.dart';
import '../core/theme/app_theme.dart';
import '../features/agent/agent_screen.dart';
import '../features/weather/weather_screen.dart';
import '../features/market/market_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/ledger/ledger_screen.dart';
import '../features/news/news_screen.dart';
import '../features/schemes/schemes_screen.dart';
import '../features/storage/storage_screen.dart';
import '../features/settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _navAnim;

  static const _mainScreens = [
    AgentScreen(),
    WeatherScreen(),
    MarketScreen(),
    FarmCalendarScreen(),
  ];

  static const _navItems = [
    _NavItem(label: 'Rahbar', icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome),
    _NavItem(label: 'Weather', icon: Icons.cloud_outlined, activeIcon: Icons.cloud),
    _NavItem(label: 'Market', icon: Icons.trending_up_outlined, activeIcon: Icons.trending_up),
    _NavItem(label: 'Calendar', icon: Icons.calendar_month_outlined, activeIcon: Icons.calendar_month),
    _NavItem(label: 'More', icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view),
  ];

  @override
  void initState() {
    super.initState();
    _navAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final conn = context.read<ConnectivityService>();
      conn.addListener(_connectivityListener);
    });
  }

  void _connectivityListener() {
    if (mounted) setState(() {});
  }

  void _onNavTap(int index) {
    if (index == 4) {
      _showMoreDrawer();
      return;
    }
    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
      _navAnim.forward(from: 0);
    }
  }

  void _showMoreDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _MoreDrawer(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final conn = context.watch<ConnectivityService>();
    final sync = context.watch<SyncService>();
    final isOffline = !conn.isOnline;

    return Scaffold(
      backgroundColor: isDark ? RColors.bgMidnight : RColors.lightBg,
      extendBody: true,
      body: Stack(
        children: [
          // ── Ambient background orbs ─────────────────────────────────────
          if (isDark) const _AmbientOrbs(),

          // ── Connectivity pill at very top ───────────────────────────────
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _ConnectivityBar(isOffline: isOffline, sync: sync, conn: conn),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: _mainScreens,
                  ),
                ),
              ],
            ),
          ),

          // ── Floating bottom nav ─────────────────────────────────────────
          Positioned(
            left: 20, right: 20,
            bottom: 20 + MediaQuery.of(context).padding.bottom,
            child: _FloatingNav(
              currentIndex: _currentIndex,
              items: _navItems,
              onTap: _onNavTap,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _navAnim.dispose();
    try {
      final conn = context.read<ConnectivityService>();
      conn.removeListener(_connectivityListener);
    } catch (_) {}
    super.dispose();
  }
}

// ── Connectivity bar ──────────────────────────────────────────────────────────

class _ConnectivityBar extends StatelessWidget {
  final bool isOffline;
  final SyncService sync;
  final ConnectivityService conn;

  const _ConnectivityBar({required this.isOffline, required this.sync, required this.conn});

  @override
  Widget build(BuildContext context) {
    if (!isOffline && !sync.isSyncing) return const SizedBox.shrink();

    final lastSync = conn.lastSyncedTime;
    final timeStr = lastSync != null ? DateFormat('hh:mm a').format(lastSync) : 'never';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      color: isOffline
          ? RColors.amber.withValues(alpha: 0.15)
          : RColors.cyan.withValues(alpha: 0.15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isOffline ? Icons.wifi_off_rounded : Icons.sync_rounded,
            size: 13,
            color: isOffline ? RColors.amber : RColors.cyan,
          ),
          const SizedBox(width: 6),
          Text(
            isOffline
                ? 'Offline Expert Mode • Last sync $timeStr'
                : 'Syncing with Gemini...',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isOffline ? RColors.amber : RColors.cyan,
            ),
          ),
          if (sync.isSyncing) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 10, height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: RColors.cyan,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Floating Nav Bar ──────────────────────────────────────────────────────────

class _FloatingNav extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;
  final bool isDark;

  const _FloatingNav({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: isDark
                ? RColors.bgCard.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark ? RColors.borderMid : RColors.lightBorder,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isActive = i == currentIndex;
              return _NavButton(
                item: item,
                isActive: isActive,
                isDark: isDark,
                onTap: () => onTap(i),
                isMore: i == 4,
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  final _NavItem item;
  final bool isActive;
  final bool isDark;
  final bool isMore;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isActive,
    required this.isDark,
    required this.isMore,
    required this.onTap,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
    _scale = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = RColors.emerald;
    final inactiveColor = widget.isDark ? RColors.textMuted : RColors.lightTextMuted;
    final color = widget.isActive ? activeColor : inactiveColor;

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: SizedBox(
          width: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: widget.isActive ? 40 : 36,
                height: widget.isActive ? 32 : 30,
                decoration: widget.isActive
                    ? BoxDecoration(
                        color: RColors.emerald.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      )
                    : null,
                child: Icon(
                  widget.isActive ? widget.item.activeIcon : widget.item.icon,
                  color: color,
                  size: widget.isActive ? 22 : 20,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.item.label,
                style: GoogleFonts.dmSans(
                  fontSize: 9.5,
                  fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}

// ── Ambient Background Orbs ───────────────────────────────────────────────────

class _AmbientOrbs extends StatefulWidget {
  const _AmbientOrbs();
  @override
  State<_AmbientOrbs> createState() => _AmbientOrbsState();
}

class _AmbientOrbsState extends State<_AmbientOrbs> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => SizedBox.expand(
        child: Stack(
          children: [
            // Top-left orb
            Positioned(
              top: -80 + (_anim.value * 30),
              left: -60 + (_anim.value * 20),
              child: _Orb(
                size: 300,
                color: RColors.emerald.withValues(alpha: 0.06 + _anim.value * 0.04),
              ),
            ),
            // Top-right orb
            Positioned(
              top: size.height * 0.1 - (_anim.value * 20),
              right: -80 + (_anim.value * 15),
              child: _Orb(
                size: 220,
                color: RColors.cyan.withValues(alpha: 0.04 + _anim.value * 0.03),
              ),
            ),
            // Center-bottom orb
            Positioned(
              bottom: size.height * 0.2 + (_anim.value * 25),
              left: size.width * 0.3,
              child: _Orb(
                size: 180,
                color: RColors.amber.withValues(alpha: 0.025 + _anim.value * 0.015),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;
  const _Orb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ),
    ),
  );
}

// ── More Drawer ───────────────────────────────────────────────────────────────

class _MoreDrawer extends StatelessWidget {
  const _MoreDrawer();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final items = [
      _DrawerItem(icon: Icons.account_balance_wallet_outlined, label: 'Ledger', subtitle: 'Income & expenses', color: RColors.emerald, screen: const LedgerScreen()),
      _DrawerItem(icon: Icons.newspaper_outlined, label: 'Kisan News', subtitle: 'Agriculture alerts', color: RColors.cyan, screen: const NewsScreen()),
      _DrawerItem(icon: Icons.gavel_outlined, label: 'Gov Schemes', subtitle: 'Subsidies & support', color: RColors.amber, screen: const SchemesScreen()),
      _DrawerItem(icon: Icons.warehouse_outlined, label: 'Cold Storage', subtitle: 'Find warehouses', color: const Color(0xFF8B5CF6), screen: const StorageScreen()),
    ];

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? RColors.bgCard.withValues(alpha: 0.95) : Colors.white.withValues(alpha: 0.97),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: isDark ? RColors.borderMid : RColors.lightBorder, width: 1),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? RColors.borderMid : RColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Text('Tools', style: Theme.of(context).textTheme.titleLarge),
                      const Spacer(),
                      // Settings button
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDark ? RColors.bgElevated : RColors.lightCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isDark ? RColors.borderMid : RColors.lightBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.settings_outlined, size: 14, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                              const SizedBox(width: 4),
                              Text('Settings', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...items.map((item) => _DrawerTile(item: item, isDark: isDark)),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final _DrawerItem item;
  final bool isDark;
  const _DrawerTile({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
      leading: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: item.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(item.icon, color: item.color, size: 22),
      ),
      title: Text(item.label, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: Text(item.subtitle, style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
      trailing: Icon(Icons.chevron_right, color: isDark ? RColors.textFaint : RColors.lightBorder),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => _ScreenWrapper(title: item.label, child: item.screen)));
      },
    );
  }
}

class _ScreenWrapper extends StatelessWidget {
  final String title;
  final Widget child;
  const _ScreenWrapper({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? RColors.bgMidnight : RColors.lightBg,
      appBar: AppBar(
        title: Text(title, style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: child,
    );
  }
}

// ── Data models ───────────────────────────────────────────────────────────────

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _NavItem({required this.label, required this.icon, required this.activeIcon});
}

class _DrawerItem {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final Widget screen;
  const _DrawerItem({required this.icon, required this.label, required this.subtitle, required this.color, required this.screen});
}


