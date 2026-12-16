class AppUser {
  final int id;
  final String name;
  final String email;
  final String role;
  AppUser({required this.id, required this.name, required this.email, required this.role});
  bool get isAdmin => role == 'admin';
  factory AppUser.fromJson(Map<String, dynamic> j) =>
      AppUser(id: j['id'], name: j['name'] ?? '', email: j['email'] ?? '', role: j['role'] ?? 'staff');
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email, 'role': role};
}

class Expo {
  final int id;
  final String name;
  final String? city;
  final String? startDate;
  final bool isActive;
  final int leadCount;
  Expo({required this.id, required this.name, this.city, this.startDate, this.isActive = true, this.leadCount = 0});
  factory Expo.fromJson(Map<String, dynamic> j) => Expo(
        id: j['id'],
        name: j['name'] ?? '',
        city: j['city'],
        startDate: j['start_date'],
        isActive: (j['is_active'] ?? 1) == 1,
        leadCount: int.tryParse('${j['lead_count'] ?? 0}') ?? 0,
      );
}

class Lead {
  int? id;
  int? expoId;
  String? expoName;
  String? companyName;
  String? contactPerson;
  String? designation;
  String? phone;
  String? altPhone;
  String? email;
  String? website;
  String? companyAddress;
  String? city;
  String? industry;
  String? productInterest;
  String? rating; // hot / warm / cold
  String? notes;
  String source; // qr / card / manual
  String? rawText;
  String? capturedByName;
  int? capturedBy;
  String? createdAt;

  Lead({
    this.id, this.expoId, this.expoName, this.companyName, this.contactPerson, this.designation,
    this.phone, this.altPhone, this.email, this.website, this.companyAddress, this.city, this.industry,
    this.productInterest, this.rating, this.notes, this.source = 'manual', this.rawText,
    this.capturedByName, this.capturedBy, this.createdAt,
  });

  factory Lead.fromJson(Map<String, dynamic> j) => Lead(
        id: j['id'],
        expoId: j['expo_id'],
        expoName: j['expo_name'],
        companyName: j['company_name'],
        contactPerson: j['contact_person'],
        designation: j['designation'],
        phone: j['phone'],
        altPhone: j['alt_phone'],
        email: j['email'],
        website: j['website'],
        companyAddress: j['company_address'],
        city: j['city'],
        industry: j['industry'],
        productInterest: j['product_interest'],
        rating: j['rating'],
        notes: j['notes'],
        source: j['source'] ?? 'manual',
        rawText: j['raw_text'],
        capturedByName: j['captured_by_name'],
        capturedBy: j['captured_by'],
        createdAt: j['created_at'],
      );

  Map<String, dynamic> toJson() => {
        'expo_id': expoId,
        'company_name': companyName,
        'contact_person': contactPerson,
        'designation': designation,
        'phone': phone,
        'alt_phone': altPhone,
        'email': email,
        'website': website,
        'company_address': companyAddress,
        'city': city,
        'industry': industry,
        'product_interest': productInterest,
        'rating': rating,
        'notes': notes,
        'source': source,
        'raw_text': rawText,
      };
}
