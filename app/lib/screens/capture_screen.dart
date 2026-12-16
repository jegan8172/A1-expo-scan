import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import '../utils/contact_parser.dart';
import 'lead_form_screen.dart';
import 'qr_scan_screen.dart';

class CaptureScreen extends StatefulWidget {
  final VoidCallback onSaved;
  final Widget? accountMenu;
  const CaptureScreen({super.key, required this.onSaved, this.accountMenu});
  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  List<Expo> _expos = [];
  int? _expoId;
  bool _loading = true;
  bool _reading = false;
  int _myToday = 0;
  int _myTotal = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final expos = await Api.instance.expos(activeOnly: true);
      final p = await SharedPreferences.getInstance();
      final saved = p.getInt('expo_id');
      _loadMyStats();
      setState(() {
        _expos = expos;
        _expoId = expos.any((e) => e.id == saved) ? saved : (expos.isNotEmpty ? expos.first.id : null);
      });
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMyStats() async {
    try {
      final st = await Api.instance.stats({'captured_by': '${Api.instance.user?.id ?? 0}'});
      final t = st['totals'] as Map;
      if (mounted) {
        setState(() {
          _myToday = int.tryParse('${t['today'] ?? 0}') ?? 0;
          _myTotal = int.tryParse('${t['total'] ?? 0}') ?? 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _setExpo(int? id) async {
    setState(() => _expoId = id);
    final p = await SharedPreferences.getInstance();
    if (id != null) await p.setInt('expo_id', id);
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _openForm(Lead lead) async {
    lead.expoId ??= _expoId;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LeadFormScreen(lead: lead, expos: _expos)),
    );
    if (saved == true) {
      _loadMyStats();
      widget.onSaved();
    }
  }

  Future<void> _scanQr() async {
    final raw = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));
    if (raw == null || raw.trim().isEmpty) return;
    await _openForm(ContactParser.parseQr(raw));
  }

  Future<void> _scanCard(ImageSource source) async {
    if (kIsWeb) {
      _snack('Visiting card reading works in the mobile app. On web, use QR or type the details.');
      return;
    }
    final img = await ImagePicker().pickImage(source: source, imageQuality: 90, maxWidth: 2000);
    if (img == null) return;
    setState(() => _reading = true);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(img.path));
      // Rebuild text block by block so each card line stays on its own line
      final text = result.blocks.expand((b) => b.lines).map((l) => l.text).join('\n');
      if (text.trim().isEmpty) {
        _snack('Could not read any text. Try again with better light and the card filling the frame.');
        return;
      }
      await _openForm(ContactParser.parseCardText(text));
    } catch (e) {
      _snack('Card reading failed: $e');
    } finally {
      await recognizer.close();
      if (mounted) setState(() => _reading = false);
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  Future<void> _pickExpo() async {
    if (_expos.isEmpty) return;
    final id = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8, left: 4),
            child: Text('Select expo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          ..._expos.map((e) => ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                selected: e.id == _expoId,
                selectedTileColor: Brand.primary.withValues(alpha: 0.08),
                leading: const Icon(Icons.storefront_rounded),
                title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([e.city, e.startDate].whereType<String>().join(' • ')),
                trailing: e.id == _expoId ? const Icon(Icons.check_circle, color: Brand.primary) : null,
                onTap: () => Navigator.pop(ctx, e.id),
              )),
        ]),
      ),
    );
    if (id != null) _setExpo(id);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final expo = _expos.where((e) => e.id == _expoId).firstOrNull;
    final name = (Api.instance.user?.name ?? '').split(' ').first;
    final wide = MediaQuery.of(context).size.width >= 900;
    final top = MediaQuery.of(context).padding.top;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: EdgeInsets.zero, children: [
        // ---------- Hero header ----------
        HeroPanel(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
          padding: EdgeInsets.fromLTRB(20, top + (wide ? 24 : 14), 12, 26),
          child: MaxWidth(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.auto_awesome_rounded, size: 14, color: Brand.gold),
                    const SizedBox(width: 6),
                    Text('A1 EXPO LEADS',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
                  ]),
                ),
                const Spacer(),
                if (!wide && widget.accountMenu != null) widget.accountMenu!,
              ]),
              const SizedBox(height: 18),
              Text('$_greeting,', style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 15, fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(name.isEmpty ? 'Welcome' : name,
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1.1)),
              const SizedBox(height: 22),
              // Expo selector
              GlassBox(
                onTap: _pickExpo,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.storefront_rounded, color: Brand.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(color: expo != null ? const Color(0xFF34D399) : Brand.gold, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(expo != null ? 'LIVE EXPO' : 'NO EXPO',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                      ]),
                      const SizedBox(height: 2),
                      Text(expo?.name ?? 'No active expo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  if (_expos.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
                      child: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                _StatPill(icon: Icons.today_rounded, label: 'Leads today', value: _myToday),
                const SizedBox(width: 12),
                _StatPill(icon: Icons.workspace_premium_rounded, label: 'My total', value: _myTotal),
              ]),
            ]),
          ),
        ),
        // ---------- Actions ----------
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 26, 16, 24),
          child: MaxWidth(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_expos.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E6),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFDE3A7)),
                    ),
                    child: const Row(children: [
                      Icon(Icons.info_outline_rounded, color: Color(0xFFB7791F)),
                      SizedBox(width: 10),
                      Expanded(child: Text('No active expo yet. An admin can add one in the Admin tab. You can still save leads.')),
                    ]),
                  ),
                ),
              const FadeSlideIn(child: SectionTitle('Capture a visitor', subtitle: 'Pick the fastest way to save this lead')),
              const SizedBox(height: 14),
              FadeSlideIn(delayMs: 90, child: Row(children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.qr_code_scanner_rounded,
                    title: 'Scan QR',
                    subtitle: 'Contact QR code',
                    colors: const [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                    onTap: _scanQr,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.badge_rounded,
                    title: _reading ? 'Reading…' : 'Scan card',
                    subtitle: kIsWeb ? 'Mobile app only' : 'Visiting card',
                    colors: const [Color(0xFF0E7490), Color(0xFF06B6D4)],
                    loading: _reading,
                    onTap: _reading ? null : () => _scanCard(ImageSource.camera),
                  ),
                ),
              ])),
              const SizedBox(height: 14),
              FadeSlideIn(delayMs: 180, child: PremiumCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  if (!kIsWeb)
                    _RowAction(
                      icon: Icons.photo_library_rounded,
                      color: const Color(0xFF7C3AED),
                      title: 'Card photo from gallery',
                      subtitle: 'Pick a photo you already took',
                      onTap: _reading ? null : () => _scanCard(ImageSource.gallery),
                    ),
                  if (!kIsWeb) const Divider(height: 1, indent: 72, endIndent: 16),
                  _RowAction(
                    icon: Icons.edit_note_rounded,
                    color: const Color(0xFFEA580C),
                    title: 'Type details manually',
                    subtitle: 'For visitors without a card',
                    onTap: () => _openForm(Lead(source: 'manual')),
                  ),
                ]),
              )),
              const SizedBox(height: 16),
              FadeSlideIn(delayMs: 260, child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Brand.primary.withValues(alpha: 0.07), Brand.accent.withValues(alpha: 0.07)]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(children: [
                  IconBadge(icon: Icons.tips_and_updates_rounded, color: Brand.primary, size: 36),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Pro tip: hold the card flat in good light so all the text sits inside the frame.',
                        style: TextStyle(color: Brand.muted, fontSize: 13, height: 1.35)),
                  ),
                ]),
              )),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  const _StatPill({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Expanded(
        child: GlassBox(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CountUp(value, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.1)),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: Brand.gold, size: 18),
            ),
          ]),
        ),
      );
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> colors;
  final VoidCallback? onTap;
  final bool loading;
  const _ActionTile({required this.icon, required this.title, required this.subtitle, required this.colors, this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          height: 172,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.38), blurRadius: 18, offset: const Offset(0, 9))],
          ),
          child: Shine(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Stack(children: [
                // big faded watermark icon
                Positioned(right: -18, bottom: -18, child: Icon(icon, size: 120, color: Colors.white.withValues(alpha: 0.10))),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: loading
                            ? const Padding(padding: EdgeInsets.all(13), child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : Icon(icon, color: Colors.white, size: 28),
                      ),
                      const Spacer(),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.95), shape: BoxShape.circle),
                        child: Icon(Icons.arrow_outward_rounded, size: 17, color: colors.first),
                      ),
                    ]),
                    const Spacer(),
                    Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 12.5, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}
class _RowAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _RowAction({required this.icon, required this.color, required this.title, required this.subtitle, this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        pressedScale: 0.98,
        hoverLift: 0,
        child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: IconBadge(icon: icon, color: color, size: 44),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
        trailing: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: Brand.bg, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.chevron_right_rounded, color: Brand.muted),
        ),
      ));
}