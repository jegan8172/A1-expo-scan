import 'package:flutter_test/flutter_test.dart';
import 'package:a1_expo_leads/utils/contact_parser.dart';

void main() {
  test('vCard QR', () {
    final l = ContactParser.parseQr('BEGIN:VCARD\nVERSION:3.0\nN:Kumar;Ravi\nFN:Ravi Kumar\nORG:Sri Textiles Pvt Ltd\nTITLE:Purchase Manager\n'
        'TEL;TYPE=CELL:98765 43210\nTEL;TYPE=WORK:0422-2345678\nEMAIL:ravi@sritex.com\nADR;TYPE=WORK:;;12 Avinashi Road;Coimbatore;TN;641018;India\nEND:VCARD');
    expect(l.contactPerson, 'Ravi Kumar');
    expect(l.companyName, 'Sri Textiles Pvt Ltd');
    expect(l.designation, 'Purchase Manager');
    expect(l.phone, '+919876543210');
    expect(l.email, 'ravi@sritex.com');
    expect(l.city, 'Coimbatore');
    expect(l.source, 'qr');
  });

  test('MECARD QR', () {
    final l = ContactParser.parseQr('MECARD:N:Shah,Amit;ORG:Shah Pharma;TEL:+919812345678;EMAIL:amit@shahpharma.in;;');
    expect(l.contactPerson, 'Amit Shah');
    expect(l.companyName, 'Shah Pharma');
    expect(l.phone, '+919812345678');
  });

  test('visiting card OCR text', () {
    const text = '''SRI MURUGAN ENGINEERING WORKS
R. Senthil Kumar
Managing Director
No. 45, SIDCO Industrial Estate, Kurichi
Coimbatore - 641 021
Mob: 94431 22334 / 0422-2678901
Email: senthil@smew.co.in
www.smew.co.in''';
    final l = ContactParser.parseCardText(text);
    expect(l.companyName, 'SRI MURUGAN ENGINEERING WORKS');
    expect(l.contactPerson, 'R. Senthil Kumar');
    expect(l.designation, 'Managing Director');
    expect(l.phone, '+919443122334');
    expect(l.altPhone, '04222678901');
    expect(l.email, 'senthil@smew.co.in');
    expect(l.website, 'www.smew.co.in');
    expect(l.city, 'Coimbatore');
    expect(l.companyAddress, contains('SIDCO'));
  });
}
