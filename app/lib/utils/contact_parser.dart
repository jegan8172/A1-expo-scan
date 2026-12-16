import '../models.dart';

/// Turns a scanned QR payload or OCR text from a visiting card into a Lead.
class ContactParser {
  static final _email = RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}');
  static final _web = RegExp(r'\b((?:https?://)?(?:www\.)[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+(?:/\S*)?)', caseSensitive: false);
  static final _phone = RegExp(r'(?:\+?\d[\d\s\-().]{7,}\d)');
  static final _pin = RegExp(r'\b\d{3}\s?\d{3}\b');

  static const _companyWords = [
    'pvt', 'private', 'ltd', 'limited', 'llp', 'inc', 'corp', 'company', 'co.', 'industries', 'industry',
    'enterprises', 'engineering', 'engineers', 'solutions', 'technologies', 'tech', 'systems', 'traders',
    'trading', 'exports', 'impex', 'mills', 'group', 'associates', 'agencies', 'works', 'manufacturing',
    'manufacturers', 'textiles', 'foods', 'pharma', 'chemicals', 'polymers', 'plastics', 'steels', 'motors',
  ];
  static const _designationWords = [
    'director', 'manager', 'ceo', 'cto', 'cfo', 'coo', 'founder', 'proprietor', 'partner', 'owner', 'head',
    'engineer', 'executive', 'officer', 'president', 'chairman', 'consultant', 'sales', 'marketing',
    'purchase', 'md', 'gm', 'agm', 'dgm', 'supervisor', 'incharge', 'in-charge', 'lead', 'admin',
  ];
  static const _addressWords = [
    'road', 'rd', 'street', 'st.', 'nagar', 'colony', 'avenue', 'lane', 'layout', 'sector', 'phase', 'plot',
    'no.', 'no:', 'floor', 'building', 'complex', 'estate', 'industrial', 'sipcot', 'midc', 'gidc', 'main',
    'cross', 'near', 'opp', 'post', 'district', 'dist', 'taluk', 'village', 'area', 'park', 'block', 'salai',
    'puram', 'pet', 'pettai', 'palayam', 'pin', 'india', 'tamil nadu', 'karnataka', 'kerala', 'maharashtra',
    'gujarat', 'telangana', 'andhra', 'delhi',
  ];

  /// QR codes: vCard, MECARD, mailto/tel, a web link, or plain text (treated like a card).
  static Lead parseQr(String raw) {
    final text = raw.trim();
    final upper = text.toUpperCase();
    Lead lead;
    if (upper.startsWith('BEGIN:VCARD')) {
      lead = _parseVCard(text);
    } else if (upper.startsWith('MECARD:')) {
      lead = _parseMeCard(text);
    } else if (upper.startsWith('MAILTO:')) {
      lead = Lead(email: text.substring(7).split('?').first);
    } else if (upper.startsWith('TEL:')) {
      lead = Lead(phone: _cleanPhone(text.substring(4)));
    } else if (RegExp(r'^https?://', caseSensitive: false).hasMatch(text) && !text.contains('\n')) {
      lead = Lead(website: text);
    } else {
      lead = parseCardText(text);
    }
    lead.source = 'qr';
    lead.rawText = raw;
    return lead;
  }

  static Lead _parseVCard(String text) {
    // Unfold folded lines
    final lines = text.replaceAll(RegExp(r'\r?\n[ \t]'), '').split(RegExp(r'\r?\n'));
    final lead = Lead();
    final phones = <String>[];
    for (final line in lines) {
      final idx = line.indexOf(':');
      if (idx < 0) continue;
      final keyPart = line.substring(0, idx).toUpperCase();
      final value = _unescape(line.substring(idx + 1)).trim();
      if (value.isEmpty) continue;
      final key = keyPart.split(';').first.split('.').last;
      switch (key) {
        case 'FN':
          lead.contactPerson = value;
          break;
        case 'N':
          if (lead.contactPerson == null) {
            final p = value.split(';');
            lead.contactPerson = [p.length > 1 ? p[1] : '', p[0]].where((s) => s.trim().isNotEmpty).join(' ');
          }
          break;
        case 'ORG':
          lead.companyName = value.replaceAll(';', ' ').trim();
          break;
        case 'TITLE':
        case 'ROLE':
          lead.designation ??= value;
          break;
        case 'TEL':
          phones.add(_cleanPhone(value));
          break;
        case 'EMAIL':
          lead.email ??= value;
          break;
        case 'URL':
          lead.website ??= value;
          break;
        case 'ADR':
          final parts = value.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
          lead.companyAddress = parts.join(', ');
          // ADR: pobox;ext;street;city;region;postal;country
          final raw = value.split(';');
          if (raw.length > 3 && raw[3].trim().isNotEmpty) lead.city = raw[3].trim();
          break;
        case 'NOTE':
          lead.notes = value;
          break;
      }
    }
    if (phones.isNotEmpty) lead.phone = phones[0];
    if (phones.length > 1) lead.altPhone = phones[1];
    return lead;
  }

  static Lead _parseMeCard(String text) {
    final body = text.substring(7);
    final lead = Lead();
    final phones = <String>[];
    for (final part in body.split(RegExp(r'(?<!\\);'))) {
      final idx = part.indexOf(':');
      if (idx < 0) continue;
      final k = part.substring(0, idx).toUpperCase();
      final v = _unescape(part.substring(idx + 1)).trim();
      if (v.isEmpty) continue;
      switch (k) {
        case 'N':
          final p = v.split(',');
          lead.contactPerson = p.length > 1 ? '${p[1].trim()} ${p[0].trim()}' : v;
          break;
        case 'ORG':
          lead.companyName = v;
          break;
        case 'TEL':
          phones.add(_cleanPhone(v));
          break;
        case 'EMAIL':
          lead.email = v;
          break;
        case 'URL':
          lead.website = v;
          break;
        case 'ADR':
          lead.companyAddress = v;
          break;
        case 'NOTE':
          lead.notes = v;
          break;
      }
    }
    if (phones.isNotEmpty) lead.phone = phones[0];
    if (phones.length > 1) lead.altPhone = phones[1];
    return lead;
  }

  /// Best-effort sorting of OCR text from a visiting card into fields. Staff always review before saving.
  static Lead parseCardText(String text) {
    final lead = Lead(source: 'card', rawText: text);
    var lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((l) => l.length > 1)
        .toList();

    // Emails
    final emails = _email.allMatches(text).map((m) => m.group(0)!).toList();
    if (emails.isNotEmpty) lead.email = emails.first.toLowerCase();

    // Website
    final web = _web.firstMatch(text.replaceAll(_email, ' '));
    if (web != null) lead.website = web.group(1);

    // Phones
    final phones = <String>[];
    for (final line in lines) {
      final clean = line.replaceAll(_email, ' ');
      for (final m in _phone.allMatches(clean)) {
        final digits = m.group(0)!.replaceAll(RegExp(r'\D'), '');
        if (digits.length >= 10 && digits.length <= 13) phones.add(_cleanPhone(m.group(0)!));
      }
    }
    final uniquePhones = phones.toSet().toList();
    // Prefer mobile numbers first
    uniquePhones.sort((a, b) => (_isMobile(b) ? 1 : 0) - (_isMobile(a) ? 1 : 0));
    if (uniquePhones.isNotEmpty) lead.phone = uniquePhones[0];
    if (uniquePhones.length > 1) lead.altPhone = uniquePhones[1];

    // Remove lines that are only contact info
    bool isContactLine(String l) {
      final lower = l.toLowerCase();
      final stripped = l.replaceAll(_email, '').replaceAll(_web, '').replaceAll(_phone, '');
      final labels = RegExp(r'\b(ph|phone|mob|mobile|cell|tel|fax|email|e-mail|mail|web|website|www|m|p|t|e|w)\b\.?\s*[:\-]?',
          caseSensitive: false);
      return _email.hasMatch(l) || lower.contains('www.') || stripped.replaceAll(labels, '').replaceAll(RegExp(r'[\s:,/|]'), '').length < 3;
    }

    final rest = lines.where((l) => !isContactLine(l)).toList();

    bool hasWord(String l, List<String> words) {
      final lower = ' ${l.toLowerCase()} ';
      return words.any((w) => RegExp('(^|[^a-z])${RegExp.escape(w)}([^a-z]|\$)').hasMatch(lower));
    }

    // Company
    String? company = rest.firstWhereOrNull((l) => hasWord(l, _companyWords));
    // Designation
    String? designation = rest.firstWhereOrNull((l) => hasWord(l, _designationWords) && l != company && l.split(' ').length <= 6);

    // Address: lines with address words, pin codes or many numbers + commas
    final addressLines = <String>[];
    for (final l in rest) {
      if (l == company || l == designation) continue;
      if (hasWord(l, _addressWords) || _pin.hasMatch(l) || RegExp(r'^\d+[/,\-]?\s').hasMatch(l) || ','.allMatches(l).length >= 2) {
        addressLines.add(l);
      }
    }
    if (addressLines.isNotEmpty) {
      lead.companyAddress = addressLines.join(', ');
      // City: word(s) right before the pin code
      final pinLine = addressLines.lastWhereOrNull((l) => _pin.hasMatch(l));
      if (pinLine != null) {
        final before = pinLine.split(_pin).first.replaceAll(RegExp(r'[\-,.:]+\s*$'), '').trim();
        final seg = before.split(',').last.trim();
        if (seg.isNotEmpty && seg.length < 30) lead.city = _titleCase(seg);
      }
    }

    // Person: a 2-4 word line of letters only, not company/designation/address
    final candidates = rest.where((l) =>
        l != company &&
        l != designation &&
        !addressLines.contains(l) &&
        RegExp(r"^[A-Za-z .']+$").hasMatch(l) &&
        l.split(' ').where((w) => w.isNotEmpty).length.between(1, 4) &&
        !hasWord(l, _companyWords) &&
        !hasWord(l, _designationWords));
    String? person = candidates.firstOrNull;

    // If designation sits right under/above a name-like line, prefer that line
    if (designation != null) {
      final i = rest.indexOf(designation);
      for (final j in [i - 1, i + 1]) {
        if (j >= 0 && j < rest.length && candidates.contains(rest[j])) {
          person = rest[j];
          break;
        }
      }
    }

    // Fall back: company = first remaining line in CAPS, or first line
    company ??= rest.firstWhereOrNull((l) =>
        l != person && l != designation && !addressLines.contains(l) && l == l.toUpperCase() && RegExp(r'[A-Z]{3,}').hasMatch(l));
    company ??= rest.firstWhereOrNull((l) => l != person && l != designation && !addressLines.contains(l));

    lead.companyName = company;
    lead.contactPerson = person != null ? _titleCase(person) : null;
    lead.designation = designation;
    return lead;
  }

  static bool _isMobile(String p) {
    final d = p.replaceAll(RegExp(r'\D'), '');
    final last10 = d.length >= 10 ? d.substring(d.length - 10) : d;
    return RegExp(r'^[6-9]').hasMatch(last10);
  }

  static String _cleanPhone(String p) {
    var s = p.replaceAll(RegExp(r'[^\d+]'), '');
    if (s.startsWith('0091')) s = '+91${s.substring(4)}';
    if (!s.startsWith('+') && s.length == 12 && s.startsWith('91')) s = '+$s';
    if (!s.startsWith('+') && s.length == 11 && s.startsWith('0') && RegExp(r'^0[6-9]').hasMatch(s)) s = s.substring(1);
    if (!s.startsWith('+') && s.length == 10 && RegExp(r'^[6-9]').hasMatch(s)) s = '+91$s';
    return s;
  }

  static String _unescape(String s) =>
      s.replaceAll(r'\n', ', ').replaceAll(r'\N', ', ').replaceAll(r'\,', ',').replaceAll(r'\;', ';').replaceAll(r'\:', ':');

  static String _titleCase(String s) => s
      .split(' ')
      .map((w) => w.isEmpty ? w : (w.length <= 2 && w.endsWith('.') ? w.toUpperCase() : w[0].toUpperCase() + w.substring(1).toLowerCase()))
      .join(' ');
}

extension _IterX<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }

  T? get firstOrNull => isEmpty ? null : first;
}

extension _ListX<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (final e in reversed) {
      if (test(e)) return e;
    }
    return null;
  }
}

extension _IntX on int {
  bool between(int a, int b) => this >= a && this <= b;
}
