import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  @override
  String toString() => message;
}

class Api {
  Api._();
  static final Api instance = Api._();

  String? token;
  AppUser? user;
  void Function()? onLoggedOut;

  Future<void> loadSession() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    final u = p.getString('user');
    if (u != null) user = AppUser.fromJson(jsonDecode(u));
    if (token != null) {
      try {
        user = AppUser.fromJson(await _get('/auth/me'));
      } on ApiException catch (e) {
        if (e.status == 401) await logout(notify: false);
      } catch (_) {/* offline: keep cached session */}
    }
  }

  Future<void> login(String email, String password) async {
    final res = await _send('POST', '/auth/login', {'email': email, 'password': password}, auth: false);
    token = res['token'];
    user = AppUser.fromJson(res['user']);
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token!);
    await p.setString('user', jsonEncode(user!.toJson()));
  }

  Future<void> logout({bool notify = true}) async {
    token = null;
    user = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
    if (notify) onLoggedOut?.call();
  }

  Future<void> changePassword(String current, String next) =>
      _send('POST', '/auth/change-password', {'currentPassword': current, 'newPassword': next});

  // ---- Expos
  Future<List<Expo>> expos({bool activeOnly = false}) async {
    final list = await _get('/expos${activeOnly ? '?active=1' : ''}') as List;
    return list.map((e) => Expo.fromJson(e)).toList();
  }

  Future<void> createExpo(Map<String, dynamic> data) => _send('POST', '/expos', data);
  Future<void> updateExpo(int id, Map<String, dynamic> data) => _send('PUT', '/expos/$id', data);

  // ---- Leads
  Future<(int, List<Lead>)> leads(Map<String, String> filters, {int offset = 0, int limit = 50}) async {
    final q = {...filters, 'offset': '$offset', 'limit': '$limit'};
    final res = await _get('/leads?${Uri(queryParameters: q).query}');
    final rows = (res['rows'] as List).map((e) => Lead.fromJson(e)).toList();
    return (int.tryParse('${res['total']}') ?? rows.length, rows);
  }

  Future<Map<String, dynamic>> stats(Map<String, String> filters) async =>
      await _get('/leads/stats?${Uri(queryParameters: filters).query}');

  Future<List<String>> usedIndustries() async => List<String>.from(await _get('/leads/industries'));

  Future<List<Lead>> checkDuplicate({String? phone, String? email}) async {
    final q = <String, String>{};
    if (phone != null && phone.isNotEmpty) q['phone'] = phone;
    if (email != null && email.isNotEmpty) q['email'] = email;
    if (q.isEmpty) return [];
    final list = await _get('/leads/check-duplicate?${Uri(queryParameters: q).query}') as List;
    return list.map((e) => Lead.fromJson(e)).toList();
  }

  Future<int> createLead(Lead lead) async => (await _send('POST', '/leads', lead.toJson()))['id'];
  Future<void> updateLead(Lead lead) => _send('PUT', '/leads/${lead.id}', lead.toJson());
  Future<void> deleteLead(int id) => _send('DELETE', '/leads/$id', null);

  Uri exportUrl(Map<String, String> filters) =>
      Uri.parse('$apiBaseUrl/leads/export').replace(queryParameters: {...filters, 'access_token': token ?? ''});

  // ---- Users (admin)
  Future<List<Map<String, dynamic>>> users() async => List<Map<String, dynamic>>.from(await _get('/users'));
  Future<void> createUser(Map<String, dynamic> data) => _send('POST', '/users', data);
  Future<void> updateUser(int id, Map<String, dynamic> data) => _send('PUT', '/users/$id', data);

  // ---- HTTP helpers
  Map<String, String> _headers({bool auth = true}) => {
        'Content-Type': 'application/json',
        if (auth && token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _get(String path) async {
    final r = await http.get(Uri.parse('$apiBaseUrl$path'), headers: _headers()).timeout(const Duration(seconds: 20));
    return _handle(r);
  }

  Future<dynamic> _send(String method, String path, Map<String, dynamic>? body, {bool auth = true}) async {
    final req = http.Request(method, Uri.parse('$apiBaseUrl$path'))..headers.addAll(_headers(auth: auth));
    if (body != null) req.body = jsonEncode(body);
    final r = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 20)));
    return _handle(r);
  }

  dynamic _handle(http.Response r) {
    dynamic data;
    try {
      data = r.body.isEmpty ? null : jsonDecode(r.body);
    } catch (_) {
      data = null;
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    final msg = (data is Map && data['error'] != null) ? data['error'] as String : 'Request failed (${r.statusCode})';
    if (r.statusCode == 401 && token != null) logout();
    throw ApiException(msg, r.statusCode);
  }
}
