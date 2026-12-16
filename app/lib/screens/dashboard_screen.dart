import 'package:flutter/material.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/fx.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  List<Expo> _expos = [];
  int? _expoId;
  Map<String, dynamic>? _stats;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() => _loading = true);
    try {
      final expos = await Api.instance.expos();
      final stats = await Api.instance.stats({if (_expoId != null) 'expo_id': '$_expoId'});
      if (mounted) setState(() { _expos = expos; _stats = stats; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _n(dynamic v) => int.tryParse('${v ?? 0}') ?? 0;

  @override
  Widget build(BuildContext context) {
    if (_loading && _stats == null) return const Center(child: CircularProgressIndicator());
    final t = (_stats?['totals'] ?? {}) as Map;
    final byIndustry = List<Map>.from(_stats?['byIndustry'] ?? []);
    final byStaff = List<Map>.from(_stats?['byStaff'] ?? []);
    final total = _n(t['total']);
    final hot = _n(t['hot']), warm = _n(t['warm']), cold = _n(t['cold']);
    final rated = hot + warm + cold;
    final expo = _expos.where((e) => e.id == _expoId).firstOrNull;
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        MaxWidth(
          width: 900,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Expo filter
            Align(
              alignment: Alignment.centerLeft,
              child: PopupMenuButton<int?>(
                onSelected: (v) {
                  setState(() => _expoId = v);
                  reload();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem<int?>(value: null, child: Text('All expos')),
                  ..._expos.map((e) => PopupMenuItem<int?>(value: e.id, child: Text('${e.name} (${e.leadCount})'))),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: Brand.shadow()),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.storefront_rounded, size: 18, color: Brand.primary),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: Text(expo?.name ?? 'All expos',
                          overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.expand_more_rounded, color: Brand.muted),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Hero
            FadeSlideIn(child: HeroPanel(
              padding: const EdgeInsets.all(22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('TOTAL LEADS',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                      const SizedBox(height: 4),
                      CountUp(total,
                          style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -1.5)),
                    ]),
                  ),
                  GlassBox(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.trending_up_rounded, color: Color(0xFF34D399), size: 18),
                        const SizedBox(width: 4),
                        CountUp(_n(t['today']), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                      ]),
                      Text('today', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                // Hot / warm / cold split bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 10,
                    child: rated == 0
                        ? Container(color: Colors.white.withValues(alpha: 0.15))
                        : Row(children: [
                            if (hot > 0) Expanded(flex: hot, child: Container(color: Brand.hot)),
                            if (warm > 0) Expanded(flex: warm, child: Container(color: Brand.warm)),
                            if (cold > 0) Expanded(flex: cold, child: Container(color: const Color(0xFF60A5FA))),
                          ]),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  rated == 0 ? 'No leads rated yet' : '${(hot * 100 / rated).round()}% of rated leads are hot',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ]),
            )),
            const SizedBox(height: 14),
            FadeSlideIn(delayMs: 100, child: Row(children: [
              _tile('Hot', hot, Icons.local_fire_department_rounded, Brand.hot),
              const SizedBox(width: 12),
              _tile('Warm', warm, Icons.wb_sunny_rounded, Brand.warm),
              const SizedBox(width: 12),
              _tile('Cold', cold, Icons.ac_unit_rounded, Brand.cold),
            ])),
            const SizedBox(height: 16),
            FadeSlideIn(delayMs: 200, child: _bars('Leads by industry', Icons.category_rounded, byIndustry.map((r) => (r['industry'].toString(), _n(r['count']))).toList())),
            const SizedBox(height: 16),
            FadeSlideIn(delayMs: 300, child: _bars('Leads by staff', Icons.groups_rounded, byStaff.map((r) => (r['staff'].toString(), _n(r['count']))).toList(), leaderboard: true)),
          ]),
        ),
      ]),
    );
  }

  Widget _tile(String label, int value, IconData icon, Color color) => Expanded(
        child: PremiumCard(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconBadge(icon: icon, color: color, size: 38, solid: true),
            const SizedBox(height: 12),
            CountUp(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Brand.ink, height: 1.1)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Brand.muted, fontSize: 13)),
          ]),
        ),
      );

  Widget _bars(String title, IconData icon, List<(String, int)> rows, {bool leaderboard = false}) {
    final max = rows.isEmpty ? 1 : rows.map((r) => r.$2).reduce((a, b) => a > b ? a : b);
    const medals = [Color(0xFFF5B942), Color(0xFFA8B3C7), Color(0xFFD08B5B)];
    return SectionCard(
      title: title,
      icon: icon,
      children: [
        if (rows.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No data yet', style: TextStyle(color: Brand.muted))),
        for (final (i, r) in rows.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                if (leaderboard) ...[
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i < 3 ? medals[i] : Brand.bg, shape: BoxShape.circle),
                    child: Text('${i + 1}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: i < 3 ? Colors.white : Brand.muted)),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(child: Text(r.$1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                Text('${r.$2}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
              ]),
              const SizedBox(height: 7),
              LayoutBuilder(
                builder: (_, c) => Stack(children: [
                  Container(height: 8, decoration: BoxDecoration(color: Brand.bg, borderRadius: BorderRadius.circular(8))),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: max == 0 ? 0 : r.$2 / max),
                    duration: Duration(milliseconds: 900 + i * 120),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Container(
                      height: 8,
                      width: c.maxWidth * v,
                      decoration: BoxDecoration(gradient: Brand.gradient, borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
      ],
    );
  }
}