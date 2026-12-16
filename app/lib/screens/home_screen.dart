import 'package:flutter/material.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import 'capture_screen.dart';
import 'leads_screen.dart';
import 'dashboard_screen.dart';
import 'admin_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _Tab {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String subtitle;
  const _Tab(this.icon, this.selectedIcon, this.label, this.subtitle);
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final _leadsKey = GlobalKey<LeadsScreenState>();
  final _dashKey = GlobalKey<DashboardScreenState>();

  @override
  Widget build(BuildContext context) {
    final isAdmin = Api.instance.user?.isAdmin ?? false;
    final pages = <Widget>[
      CaptureScreen(accountMenu: _accountMenu(onDark: true), onSaved: () {
        _leadsKey.currentState?.reload();
        _dashKey.currentState?.reload();
      }),
      LeadsScreen(key: _leadsKey),
      DashboardScreen(key: _dashKey),
      if (isAdmin) const AdminScreen(),
    ];
    final tabs = <_Tab>[
      const _Tab(Icons.qr_code_scanner_rounded, Icons.qr_code_scanner_rounded, 'Capture', 'Add a new visitor'),
      const _Tab(Icons.people_alt_outlined, Icons.people_alt_rounded, 'Leads', 'Everyone you have met'),
      const _Tab(Icons.insights_outlined, Icons.insights_rounded, 'Dashboard', 'How the expo is going'),
      if (isAdmin) const _Tab(Icons.admin_panel_settings_outlined, Icons.admin_panel_settings_rounded, 'Admin', 'Expos and staff accounts'),
    ];
    if (_index >= tabs.length) _index = 0;
    final wide = MediaQuery.of(context).size.width >= 900;

    // TickerMode stops animations on hidden tabs, so they don't use the phone's CPU.
    final body = IndexedStack(
      index: _index,
      children: [for (var i = 0; i < pages.length; i++) TickerMode(enabled: i == _index, child: pages[i])],
    );
    final showAppBar = wide || _index != 0;
    return Stack(children: [
      const Positioned.fill(child: SoftBackdrop()),
      Scaffold(
      backgroundColor: Colors.transparent,
      appBar: !showAppBar
          ? null
          : AppBar(
              toolbarHeight: 76,
              backgroundColor: Colors.transparent,
              titleSpacing: 20,
              title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tabs[_index].label),
                Text(tabs[_index].subtitle,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Brand.muted, letterSpacing: 0)),
              ]),
              actions: [_accountMenu(), const SizedBox(width: 8)],
            ),
      body: wide
          ? Row(children: [
              NavigationRail(
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: Brand.hero,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [BoxShadow(color: Brand.primary.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
                    ),
                    child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
                  ),
                ),
                selectedIndex: _index,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: tabs
                    .map((t) => NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: Text(t.label)))
                    .toList(),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide ? null : _FloatingNavBar(tabs: tabs, index: _index, onTap: (i) => setState(() => _index = i)),
    ),
    ]);
  }

  Widget _accountMenu({bool onDark = false}) => PopupMenuButton<String>(
        tooltip: 'Account',
        offset: const Offset(0, 52),
        icon: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: onDark ? Colors.white.withValues(alpha: 0.5) : Brand.primary.withValues(alpha: 0.25), width: 1.5),
          ),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: onDark ? Colors.white : Brand.primary,
            child: Text(initials(Api.instance.user?.name),
                style: TextStyle(color: onDark ? Brand.navy : Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ),
        onSelected: (v) async {
          if (v == 'password') _changePassword();
          if (v == 'logout') await Api.instance.logout();
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            enabled: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Api.instance.user?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
              Text((Api.instance.user?.isAdmin ?? false) ? 'Admin' : 'Staff', style: const TextStyle(fontSize: 12, color: Brand.muted)),
            ]),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'password',
            child: Row(children: [Icon(Icons.key_rounded, size: 20, color: Brand.muted), SizedBox(width: 12), Text('Change password')]),
          ),
          const PopupMenuItem(
            value: 'logout',
            child: Row(children: [
              Icon(Icons.logout_rounded, size: 20, color: Brand.hot),
              SizedBox(width: 12),
              Text('Log out', style: TextStyle(color: Brand.hot)),
            ]),
          ),
        ],
      );

  Future<void> _changePassword() async {
    final cur = TextEditingController();
    final next = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: cur,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password', prefixIcon: Icon(Icons.lock_outline_rounded))),
          const SizedBox(height: 12),
          TextField(
              controller: next,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password (min 8)', prefixIcon: Icon(Icons.key_rounded))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await Api.instance.changePassword(cur.text, next.text);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}

/// Dark floating pill navigation bar with a sliding gradient indicator.
class _FloatingNavBar extends StatelessWidget {
  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  const _FloatingNavBar({required this.tabs, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            height: 68,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF2E1014), Brand.navy], begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              boxShadow: [BoxShadow(color: Brand.navy.withValues(alpha: 0.30), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth / tabs.length;
              return Stack(children: [
                // sliding glowing indicator
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  left: w * index,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: Brand.gradient,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      boxShadow: [BoxShadow(color: Brand.accent.withValues(alpha: 0.45), blurRadius: 14)],
                    ),
                    // glossy top highlight
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: 22,
                        margin: const EdgeInsets.fromLTRB(6, 2, 6, 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: Pressable(
                        onTap: () => onTap(i),
                        pressedScale: 0.88,
                        hoverLift: 0,
                        child: SizedBox.expand(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            AnimatedScale(
                              scale: i == index ? 1.1 : 1,
                              duration: const Duration(milliseconds: 260),
                              child: Icon(i == index ? tabs[i].selectedIcon : tabs[i].icon,
                                  color: i == index ? Colors.white : Colors.white.withValues(alpha: 0.55), size: 22),
                            ),
                            const SizedBox(height: 2),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 260),
                              style: TextStyle(
                                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                                color: i == index ? Colors.white : Colors.white.withValues(alpha: 0.55),
                                fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                                fontSize: 11,
                              ),
                              child: Text(tabs[i].label, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ]);
            }),
          ),
        ),
      );
}