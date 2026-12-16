import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import 'lead_form_screen.dart';

class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key});
  @override
  State<LeadsScreen> createState() => LeadsScreenState();
}

class LeadsScreenState extends State<LeadsScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  List<Expo> _expos = [];
  List<String> _industries = [];
  int? _expoId;
  String? _industry;
  String? _rating;
  DateTimeRange? _dates;
  List<Lead> _rows = [];
  int _total = 0;
  bool _loading = false;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadFilters();
    reload();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _loadMore();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadFilters() async {
    try {
      final e = await Api.instance.expos();
      final i = await Api.instance.usedIndustries();
      if (mounted) setState(() { _expos = e; _industries = i; });
    } catch (_) {}
  }

  String _d(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, String> get _filters => {
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
        if (_expoId != null) 'expo_id': '$_expoId',
        if (_industry != null) 'industry': _industry!,
        if (_rating != null) 'rating': _rating!,
        if (_dates != null) 'from': _d(_dates!.start),
        if (_dates != null) 'to': _d(_dates!.end),
      };

  Future<void> reload() async {
    setState(() => _loading = true);
    try {
      final (total, rows) = await Api.instance.leads(_filters);
      if (mounted) setState(() { _total = total; _rows = rows; });
      _loadFilters();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || _rows.length >= _total) return;
    _loadingMore = true;
    try {
      final (total, rows) = await Api.instance.leads(_filters, offset: _rows.length);
      if (mounted) setState(() { _total = total; _rows.addAll(rows); });
    } catch (_) {
    } finally {
      _loadingMore = false;
    }
  }

  Future<void> _export() async {
    final ok = await launchUrl(Api.instance.exportUrl(_filters), mode: LaunchMode.externalApplication);
    if (!ok && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the download')));
  }

  Future<void> _open(Lead lead) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LeadFormScreen(lead: lead, expos: _expos)),
    );
    if (changed == true) reload();
  }

  @override
  Widget build(BuildContext context) {
    final hasFilters = _expoId != null || _industry != null || _rating != null || _dates != null;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: MaxWidth(
          width: 820,
          child: Row(children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: Brand.shadow()),
                child: TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Search name, company, phone…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 400), reload);
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Tooltip(
              message: 'Download Excel',
              child: Pressable(onTap: _export, child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF15803D), Color(0xFF22C55E)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: const Color(0xFF16A34A).withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _export,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Row(children: [
                        Icon(Icons.download_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 6),
                        Text('Excel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
              )),
            ),
          ]),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          _menuChip<int>('Expo', Icons.storefront_rounded, _expoId, _expos.map((e) => (e.id, e.name)).toList(), (v) => _expoId = v),
          _menuChip<String>('Industry', Icons.category_rounded, _industry, _industries.map((i) => (i, i)).toList(), (v) => _industry = v),
          _menuChip<String>('Rating', Icons.local_fire_department_rounded, _rating,
              const [('hot', 'Hot'), ('warm', 'Warm'), ('cold', 'Cold')], (v) => _rating = v),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Pressable(onTap: () {}, hoverLift: 1, child: _chipBody(
              icon: Icons.calendar_month_rounded,
              label: _dates == null ? 'Date' : '${_d(_dates!.start)} → ${_d(_dates!.end)}',
              selected: _dates != null,
              onTap: () async {
                final r = await showDateRangePicker(
                    context: context, firstDate: DateTime(2023), lastDate: DateTime.now().add(const Duration(days: 1)), initialDateRange: _dates);
                setState(() => _dates = r);
                reload();
              },
            )),
          ),
          if (hasFilters)
            TextButton.icon(
              onPressed: () {
                setState(() { _expoId = null; _industry = null; _rating = null; _dates = null; });
                reload();
              },
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Clear'),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        child: MaxWidth(
          width: 820,
          child: Row(children: [
            Text('$_total', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Brand.ink)),
            Text(' lead${_total == 1 ? '' : 's'}', style: const TextStyle(fontSize: 15, color: Brand.muted, fontWeight: FontWeight.w600)),
            const Spacer(),
            if (_loading) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
        ),
      ),
      Expanded(
        child: _loading && _rows.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: reload,
                child: _rows.isEmpty
                    ? ListView(children: [
                        EmptyState(
                          icon: Icons.people_alt_rounded,
                          title: hasFilters || _search.text.isNotEmpty ? 'No matching leads' : 'No leads yet',
                          message: hasFilters || _search.text.isNotEmpty
                              ? 'Try a different search or clear the filters.'
                              : 'Leads you capture at the expo will show up here.',
                        ),
                      ])
                    : ListView.separated(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => MaxWidth(
                          width: 820,
                          child: FadeSlideIn(
                            key: ValueKey(_rows[i].id),
                            delayMs: i < 8 ? i * 60 : 0,
                            child: _LeadCard(lead: _rows[i], onTap: () => _open(_rows[i])),
                          ),
                        ),
                      ),
              ),
      ),
    ]);
  }

  Widget _chipBody({required IconData icon, required String label, required bool selected, VoidCallback? onTap}) => AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: selected ? Brand.gradient : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: selected ? [BoxShadow(color: Brand.primary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))] : Brand.shadow(),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16, color: selected ? Colors.white : Brand.primary),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? Colors.white : Brand.ink)),
                if (onTap != null && !selected) ...[
                  const SizedBox(width: 2),
                  const Icon(Icons.expand_more_rounded, size: 18, color: Brand.muted),
                ],
              ]),
            ),
          ),
        ),
      );

  Widget _menuChip<T>(String label, IconData icon, T? value, List<(T, String)> options, void Function(T?) set) {
    final selectedLabel = options.where((o) => o.$1 == value).map((o) => o.$2).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 4, bottom: 8),
      child: PopupMenuButton<T?>(
        onSelected: (v) {
          setState(() => set(v));
          reload();
        },
        itemBuilder: (_) => [
          PopupMenuItem<T?>(value: null, child: Text('All ${label.toLowerCase()}s')),
          ...options.map((o) => PopupMenuItem<T?>(value: o.$1, child: Text(o.$2))),
        ],
        child: Pressable(onTap: null, hoverLift: 1, child: IgnorePointer(child: _chipBody(icon: icon, label: selectedLabel ?? label, selected: value != null, onTap: () {}))),
      ),
    );
  }
}


class _LeadCard extends StatelessWidget {
  final Lead lead;
  final VoidCallback onTap;
  const _LeadCard({required this.lead, required this.onTap});

  String get _digits => (lead.phone ?? '').replaceAll(RegExp(r'[^\d]'), '');

  Future<void> _launch(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final l = lead;
    final color = Brand.rating(l.rating);
    final title = l.companyName ?? l.contactPerson ?? l.email ?? l.phone ?? 'Lead #${l.id}';
    final person = [l.contactPerson, l.designation].whereType<String>().join(' • ');
    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(gradient: Brand.hero, borderRadius: BorderRadius.circular(16)),
              alignment: Alignment.center,
              child: Text(initials(title), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            if (l.rating != null)
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                ),
              ),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
              if (person.isNotEmpty && l.companyName != null) ...[
                const SizedBox(height: 1),
                Text(person, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Brand.muted, fontSize: 13)),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          Text(_niceDate(l.createdAt), style: const TextStyle(fontSize: 11.5, color: Brand.muted, fontWeight: FontWeight.w600)),
        ]),
        if (l.rating != null || l.industry != null || l.expoName != null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (l.rating != null) _Tag(l.rating!.toUpperCase(), color, filled: true, icon: _ratingIcon(l.rating!)),
            if (l.industry != null) _Tag(l.industry!, const Color(0xFF0E7490)),
            if (l.expoName != null) _Tag(l.expoName!, Brand.primary, icon: Icons.storefront_rounded),
          ]),
        ],
        if (l.phone != null || l.email != null || l.capturedByName != null) ...[
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(children: [
            if (l.phone != null) ...[
              _QuickAction(icon: Icons.call_rounded, color: const Color(0xFF2563EB), tooltip: 'Call', onTap: () => _launch(Uri.parse('tel:${l.phone}'))),
              _QuickAction(
                icon: Icons.chat_rounded,
                color: const Color(0xFF16A34A),
                tooltip: 'WhatsApp',
                onTap: () => _launch(Uri.parse('https://wa.me/${_digits.length == 10 ? '91$_digits' : _digits}')),
              ),
            ],
            if (l.email != null)
              _QuickAction(icon: Icons.mail_rounded, color: const Color(0xFFEA580C), tooltip: 'Email', onTap: () => _launch(Uri.parse('mailto:${l.email}'))),
            const Spacer(),
            if (l.capturedByName != null)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.person_rounded, size: 14, color: Brand.muted),
                const SizedBox(width: 4),
                Text(l.capturedByName!, style: const TextStyle(fontSize: 12, color: Brand.muted, fontWeight: FontWeight.w600)),
              ]),
          ]),
        ],
      ]),
    );
  }

  static IconData _ratingIcon(String r) => switch (r) {
        'hot' => Icons.local_fire_department_rounded,
        'warm' => Icons.wb_sunny_rounded,
        _ => Icons.ac_unit_rounded,
      };

  static String _niceDate(String? s) {
    final d = DateTime.tryParse((s ?? '').replaceFirst(' ', 'T'));
    if (d == null) return (s ?? '').split(' ').first;
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      return 'Today $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
    }
    return '${d.day} ${m[d.month - 1]}';
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  final IconData? icon;
  const _Tag(this.text, this.color, {this.filled = false, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: filled ? color : color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: filled ? Colors.white : color), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: filled ? Colors.white : color, letterSpacing: 0.2)),
        ]),
      );
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.color, required this.tooltip, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: color.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(padding: const EdgeInsets.all(9), child: Icon(icon, size: 19, color: color)),
            ),
          ),
        ),
      );
}