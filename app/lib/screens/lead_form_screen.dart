import 'package:flutter/material.dart';
import '../config.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';

class LeadFormScreen extends StatefulWidget {
  final Lead lead;
  final List<Expo> expos;
  const LeadFormScreen({super.key, required this.lead, required this.expos});
  @override
  State<LeadFormScreen> createState() => _LeadFormScreenState();
}

class _LeadFormScreenState extends State<LeadFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Lead l = widget.lead;
  late final Map<String, TextEditingController> c = {
    'company': TextEditingController(text: l.companyName),
    'person': TextEditingController(text: l.contactPerson),
    'designation': TextEditingController(text: l.designation),
    'phone': TextEditingController(text: l.phone),
    'altPhone': TextEditingController(text: l.altPhone),
    'email': TextEditingController(text: l.email),
    'website': TextEditingController(text: l.website),
    'address': TextEditingController(text: l.companyAddress),
    'city': TextEditingController(text: l.city),
    'product': TextEditingController(text: l.productInterest),
    'notes': TextEditingController(text: l.notes),
  };
  String? _industry;
  String? _rating;
  int? _expoId;
  bool _saving = false;

  bool get _isEdit => l.id != null;

  @override
  void initState() {
    super.initState();
    _industry = l.industry;
    _rating = l.rating;
    _expoId = l.expoId;
  }

  @override
  void dispose() {
    for (final t in c.values) {
      t.dispose();
    }
    super.dispose();
  }

  String? _v(String k) => c[k]!.text.trim().isEmpty ? null : c[k]!.text.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    l
      ..companyName = _v('company')
      ..contactPerson = _v('person')
      ..designation = _v('designation')
      ..phone = _v('phone')
      ..altPhone = _v('altPhone')
      ..email = _v('email')
      ..website = _v('website')
      ..companyAddress = _v('address')
      ..city = _v('city')
      ..productInterest = _v('product')
      ..notes = _v('notes')
      ..industry = _industry
      ..rating = _rating
      ..expoId = _expoId;

    if (l.companyName == null && l.contactPerson == null && l.phone == null && l.email == null) {
      _snack('Enter at least a company, name, phone or email');
      return;
    }
    setState(() => _saving = true);
    try {
      if (!_isEdit) {
        final dups = await Api.instance.checkDuplicate(phone: l.phone, email: l.email);
        if (dups.isNotEmpty && mounted) {
          final d = dups.first;
          final go = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Possible duplicate'),
              content: Text('This phone or email is already saved:\n\n'
                  '${d.contactPerson ?? ''} ${d.companyName != null ? '(${d.companyName})' : ''}\n'
                  '${d.expoName ?? ''}  •  by ${d.capturedByName ?? 'unknown'}\n\nSave anyway?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save anyway')),
              ],
            ),
          );
          if (go != true) return;
        }
        await Api.instance.createLead(l);
      } else {
        await Api.instance.updateLead(l);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isEdit ? 'Lead updated' : 'Lead saved')));
      Navigator.of(context).pop(true);
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this lead?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.deleteLead(l.id!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      _snack('$e');
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _field(String k, String label, {IconData? icon, TextInputType? type, int lines = 1, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c[k],
          keyboardType: type,
          maxLines: lines,
          validator: validator,
          textCapitalization: type == null ? TextCapitalization.words : TextCapitalization.none,
          decoration: InputDecoration(labelText: label, prefixIcon: icon != null ? Icon(icon) : null),
        ),
      );

  Widget _two(Widget a, Widget b) => LayoutBuilder(
        builder: (_, bc) => bc.maxWidth > 520
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)])
            : Column(children: [a, b]),
      );

  Widget _ratingChip(String value, String label, IconData icon) {
    final selected = _rating == value;
    final color = Brand.rating(value);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: selected ? color : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _rating = selected ? null : value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(children: [
                Icon(icon, color: selected ? Colors.white : color),
                const SizedBox(height: 4),
                Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : color)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final industryItems = {...industries, if (_industry != null) _industry!}.toList();
    final isAdmin = Api.instance.user?.isAdmin ?? false;
    final sourceBanner = l.source != 'manual' && !_isEdit;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit lead' : 'New lead'),
        actions: [if (_isEdit && isAdmin) IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete)],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE6EAF2)))),
          child: MaxWidth(
            width: 720,
            child: SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(_isEdit ? 'Update lead' : 'Save lead'),
            )),
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            MaxWidth(
              width: 720,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (sourceBanner)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(gradient: Brand.gradient, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Icon(l.source == 'qr' ? Icons.qr_code_2_rounded : Icons.badge_rounded, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l.source == 'qr' ? 'Filled from QR code. Please check before saving.' : 'Filled from visiting card. Please check every field.',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                  ),
                SectionCard(title: 'Company', icon: Icons.business_rounded, children: [
                  if (widget.expos.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<int>(
                        initialValue: widget.expos.any((e) => e.id == _expoId) ? _expoId : null,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Expo', prefixIcon: Icon(Icons.storefront_outlined)),
                        items: widget.expos.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))).toList(),
                        onChanged: (v) => setState(() => _expoId = v),
                      ),
                    ),
                  _field('company', 'Company name', icon: Icons.business_outlined),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DropdownButtonFormField<String>(
                      initialValue: _industry,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Industry', prefixIcon: Icon(Icons.factory_outlined)),
                      items: industryItems.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
                      onChanged: (v) => setState(() => _industry = v),
                    ),
                  ),
                  _field('address', 'Company address', icon: Icons.location_on_outlined, type: TextInputType.streetAddress, lines: 3),
                  _two(_field('city', 'City', icon: Icons.location_city_outlined),
                      _field('website', 'Website', icon: Icons.language_rounded, type: TextInputType.url)),
                ]),
                const SizedBox(height: 14),
                SectionCard(title: 'Contact person', icon: Icons.person_rounded, children: [
                  _two(_field('person', 'Name', icon: Icons.person_outline_rounded),
                      _field('designation', 'Designation', icon: Icons.work_outline_rounded)),
                  _two(_field('phone', 'Phone number', icon: Icons.phone_outlined, type: TextInputType.phone),
                      _field('altPhone', 'Alternate phone', icon: Icons.phone_android_outlined, type: TextInputType.phone)),
                  _field('email', 'Email', icon: Icons.alternate_email_rounded, type: TextInputType.emailAddress, validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : 'Check the email';
                  }),
                ]),
                const SizedBox(height: 14),
                SectionCard(title: 'Lead details', icon: Icons.local_fire_department_rounded, children: [
                  Row(children: [
                    _ratingChip('hot', 'Hot', Icons.local_fire_department_rounded),
                    _ratingChip('warm', 'Warm', Icons.wb_sunny_rounded),
                    _ratingChip('cold', 'Cold', Icons.ac_unit_rounded),
                  ]),
                  const SizedBox(height: 16),
                  _field('product', 'Product interested in', icon: Icons.inventory_2_outlined),
                  _field('notes', 'Notes / requirement', icon: Icons.notes_rounded, type: TextInputType.multiline, lines: 3),
                ]),
                if (l.rawText != null && l.rawText!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Card(
                    child: ExpansionTile(
                      shape: const Border(),
                      leading: const Icon(Icons.text_snippet_outlined),
                      title: const Text('Scanned text (for checking)'),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [SelectableText(l.rawText!)],
                    ),
                  ),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
