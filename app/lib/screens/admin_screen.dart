import 'package:flutter/material.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/fx.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Expo> _expos = [];
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final e = await Api.instance.expos();
      final u = await Api.instance.users();
      if (mounted) setState(() { _expos = e; _users = u; });
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<Map<String, String>?> _dialog(String title, List<(String key, String label, bool secret)> fields, {Map<String, String>? initial}) {
    final ctrls = {for (final f in fields) f.$1: TextEditingController(text: initial?[f.$1] ?? '')};
    return showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: fields
                .map((f) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(controller: ctrls[f.$1], obscureText: f.$3, decoration: InputDecoration(labelText: f.$2)),
                    ))
                .toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrls.map((k, v) => MapEntry(k, v.text.trim()))), child: const Text('Save')),
        ],
      ),
    );
  }

  Future<void> _addExpo() async {
    final r = await _dialog('New expo', [
      ('name', 'Expo name', false),
      ('city', 'City', false),
      ('start_date', 'Start date (YYYY-MM-DD)', false),
      ('end_date', 'End date (YYYY-MM-DD)', false),
    ]);
    if (r == null || r['name']!.isEmpty) return;
    try {
      await Api.instance.createExpo(r);
      _load();
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _addUser() async {
    final r = await _dialog('New staff account', [
      ('name', 'Name', false),
      ('email', 'Email (used to log in)', false),
      ('password', 'Password (min 8)', true),
    ]);
    if (r == null) return;
    try {
      await Api.instance.createUser({...r, 'role': 'staff'});
      _snack('Account created. Share the email and password with the staff member.');
      _load();
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _resetPassword(Map<String, dynamic> u) async {
    final r = await _dialog('Reset password for ${u['name']}', [('password', 'New password (min 8)', true)]);
    if (r == null || r['password']!.isEmpty) return;
    try {
      await Api.instance.updateUser(u['id'], {'password': r['password']});
      _snack('Password updated');
    } catch (e) {
      _snack('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final me = Api.instance.user?.id;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        MaxWidth(
          width: 900,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle('Expos',
                subtitle: 'Only active expos show on the Capture screen',
                trailing: _AddButton(label: 'Add expo', icon: Icons.add_rounded, onTap: _addExpo)),
            const SizedBox(height: 12),
            PremiumCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                if (_expos.isEmpty)
                  const EmptyState(icon: Icons.storefront_rounded, title: 'No expos yet', message: 'Add your first expo to start capturing leads.'),
                for (final (i, e) in _expos.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 72, endIndent: 16),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text([e.city, e.startDate, '${e.leadCount} leads'].whereType<String>().join(' • '),
                        style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
                    value: e.isActive,
                    secondary: IconBadge(icon: Icons.storefront_rounded, color: e.isActive ? Brand.primary : Brand.muted, size: 42),
                    onChanged: (v) async {
                      try {
                        await Api.instance.updateExpo(e.id, {'is_active': v ? 1 : 0});
                        _load();
                      } catch (err) {
                        _snack('$err');
                      }
                    },
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 28),
            SectionTitle('Staff accounts',
                subtitle: 'Switch off to block someone from logging in',
                trailing: _AddButton(label: 'Add staff', icon: Icons.person_add_alt_1_rounded, onTap: _addUser)),
            const SizedBox(height: 12),
            PremiumCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                for (final (i, u) in _users.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 72, endIndent: 16),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: u['role'] == 'admin' ? Brand.hero : null,
                        color: u['role'] == 'admin' ? null : Brand.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(initials('${u['name']}'),
                          style: TextStyle(fontWeight: FontWeight.w800, color: u['role'] == 'admin' ? Colors.white : Brand.primary)),
                    ),
                    title: Row(children: [
                      Flexible(child: Text('${u['name']}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                      if (u['role'] == 'admin') ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: Brand.gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                          child: const Text('ADMIN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFB7791F))),
                        ),
                      ],
                    ]),
                    subtitle: Text(u['email'] ?? '', style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(tooltip: 'Reset password', icon: const Icon(Icons.key_rounded, color: Brand.muted), onPressed: () => _resetPassword(u)),
                      Switch(
                        value: u['is_active'] == 1,
                        onChanged: u['id'] == me
                            ? null
                            : (v) async {
                                try {
                                  await Api.instance.updateUser(u['id'], {'is_active': v});
                                  _load();
                                } catch (e) {
                                  _snack('$e');
                                }
                              },
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _AddButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _AddButton({required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(onTap: onTap, child: Container(
        decoration: BoxDecoration(
          gradient: Brand.gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Brand.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ));
}
