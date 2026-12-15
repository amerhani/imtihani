import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_config.dart';

class UserRow {
  UserRow(this.email, this.created, this.lastSeen);
  final String email;
  final DateTime? created;
  final DateTime? lastSeen;
}

/// حساب المستخدم وسجل النشاط عبر واجهات Firebase (REST): بريد وكلمة سر + Firestore.
class Cloud extends ChangeNotifier {
  Cloud._(this._p);
  final SharedPreferences _p;

  static Future<Cloud> create(SharedPreferences p) async {
    final c = Cloud._(p);
    c._email = p.getString('cloud.email');
    c._uid = p.getString('cloud.uid');
    c._idToken = p.getString('cloud.id');
    c._refresh = p.getString('cloud.refresh');
    c._adminSession = p.getString('cloud.admin') == '1';
    return c;
  }

  String? _email, _uid, _idToken, _refresh;

  /// جلسة دخلت بكلمة سر المدير (رمزها يحمل الإيميل فتقبله قواعد Firestore).
  /// الدخول بالإيميل فقط جلسة مجهولة لا تسمح بقراءة قائمة المشتركين.
  bool _adminSession = false;

  /// الإيميل هو إيميل المدير (حتى لو لم يدخل بكلمة السر بعد).
  bool get isAdminEmail =>
      kAdminEmail.isNotEmpty &&
      signedIn &&
      email.toLowerCase() == kAdminEmail.toLowerCase();

  bool get enabled => kFbApiKey.isNotEmpty && kFbProjectId.isNotEmpty;
  bool get signedIn => _uid != null && _refresh != null && _email != null;

  /// معرّف مستند المستخدم: الإيميل نفسه، فيُعدّ مرة واحدة ولو دخل من هاتفه وحاسوبه.
  String get _key =>
      Uri.encodeComponent(email.trim().toLowerCase()).replaceAll('.', '%2E');
  String get email => _email ?? '';
  bool get isAdmin =>
      kAdminEmail.isNotEmpty &&
      signedIn &&
      email.toLowerCase() == kAdminEmail.toLowerCase() &&
      _adminSession;

  Future<void> _save() async {
    Future<void> put(String k, String? v) async =>
        v == null ? _p.remove(k) : _p.setString(k, v);
    await put('cloud.email', _email);
    await put('cloud.uid', _uid);
    await put('cloud.id', _idToken);
    await put('cloud.refresh', _refresh);
    await put('cloud.admin', _adminSession ? '1' : null);
  }

  String _err(String body) {
    try {
      final m = (jsonDecode(body)['error']['message'] ?? '') as String;
      if (m.contains('EMAIL_EXISTS')) return 'هذا الإيميل مسجّل من قبل. سجّل الدخول.';
      if (m.contains('INVALID_LOGIN') ||
          m.contains('INVALID_PASSWORD') ||
          m.contains('EMAIL_NOT_FOUND')) {
        return 'الإيميل أو كلمة السر غير صحيحة.';
      }
      if (m.contains('WEAK_PASSWORD')) return 'كلمة السر ضعيفة (6 أحرف على الأقل).';
      if (m.contains('INVALID_EMAIL')) return 'صيغة الإيميل غير صحيحة.';
      if (m.contains('OPERATION_NOT_ALLOWED')) {
        return 'فعّل Email/Password في Firebase ← Authentication.';
      }
      if (m.contains('TOO_MANY')) return 'محاولات كثيرة. انتظر قليلاً.';
      return m.isEmpty ? 'تعذّر الاتصال.' : m;
    } catch (_) {
      return 'تعذّر الاتصال.';
    }
  }

  /// يرجع null عند النجاح أو رسالة الخطأ.
  Future<String?> auth(String email, String pw, {required bool create}) async {
    try {
      final ep = create ? 'signUp' : 'signInWithPassword';
      final r = await http.post(
        Uri.parse(
            'https://identitytoolkit.googleapis.com/v1/accounts:$ep?key=$kFbApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(
            {'email': email.trim(), 'password': pw, 'returnSecureToken': true}),
      );
      if (r.statusCode != 200) return _err(r.body);
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      _email = j['email'] as String?;
      _uid = j['localId'] as String?;
      _idToken = j['idToken'] as String?;
      _refresh = j['refreshToken'] as String?;
      _adminSession = true;
      await _save();
      notifyListeners();
      await touch();
      return null;
    } catch (_) {
      return 'تعذّر الاتصال بالإنترنت.';
    }
  }

  /// دخول بالإيميل فقط (بدون كلمة سر): جلسة مجهولة + حفظ الإيميل في سجل المشتركين.
  Future<String?> join(String email) async {
    final e = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      return 'اكتب الإيميل بصيغة صحيحة، مثل name@gmail.com';
    }
    try {
      if (_refresh == null || _uid == null) {
        final r = await http.post(
          Uri.parse(
              'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$kFbApiKey'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'returnSecureToken': true}),
        );
        if (r.statusCode != 200) return _err(r.body);
        final j = jsonDecode(r.body) as Map<String, dynamic>;
        _uid = j['localId'] as String?;
        _idToken = j['idToken'] as String?;
        _refresh = j['refreshToken'] as String?;
      }
      if (_email != e) _adminSession = false;
      _email = e;
      await _save();
      notifyListeners();
      await touch();
      return null;
    } catch (_) {
      return 'تعذّر الاتصال بالإنترنت.';
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      final r = await http.post(
        Uri.parse(
            'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$kFbApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'requestType': 'PASSWORD_RESET', 'email': email.trim()}),
      );
      return r.statusCode == 200 ? null : _err(r.body);
    } catch (_) {
      return 'تعذّر الاتصال بالإنترنت.';
    }
  }

  Future<void> signOut() async {
    _email = _uid = _idToken = _refresh = null;
    _adminSession = false;
    await _save();
    notifyListeners();
  }

  Future<bool> _refreshToken() async {
    if (_refresh == null) return false;
    try {
      final r = await http.post(
        Uri.parse('https://securetoken.googleapis.com/v1/token?key=$kFbApiKey'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: 'grant_type=refresh_token&refresh_token=$_refresh',
      );
      if (r.statusCode != 200) return false;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      _idToken = j['id_token'] as String?;
      _refresh = (j['refresh_token'] as String?) ?? _refresh;
      await _save();
      return true;
    } catch (_) {
      return false;
    }
  }

  String get _base =>
      'https://firestore.googleapis.com/v1/projects/$kFbProjectId/databases/(default)/documents';

  Future<http.Response> _req(
      String method, String url, {Object? body}) async {
    Future<http.Response> go() {
      final h = {
        'Authorization': 'Bearer $_idToken',
        'Content-Type': 'application/json',
      };
      final u = Uri.parse(url);
      switch (method) {
        case 'PATCH':
          return http.patch(u, headers: h, body: jsonEncode(body));
        default:
          return http.get(u, headers: h);
      }
    }

    var r = await go();
    if (r.statusCode == 401 && await _refreshToken()) r = await go();
    return r;
  }

  /// يسجّل المشترك (أول مرة) ويحدّث آخر نشاط.
  Future<void> touch() async {
    if (!enabled || !signedIn) return;
    try {
      final url = '$_base/users/$_key';
      final now = DateTime.now().toUtc().toIso8601String();
      // إنشاء أول مرة فقط (يفشل بهدوء إن كان موجوداً).
      await _req('PATCH', '$url?currentDocument.exists=false', body: {
        'fields': {
          'email': {'stringValue': email},
          'created': {'timestampValue': now},
          'lastSeen': {'timestampValue': now},
        }
      });
      await _req('PATCH', '$url?updateMask.fieldPaths=email&updateMask.fieldPaths=lastSeen',
          body: {
            'fields': {
              'email': {'stringValue': email},
              'lastSeen': {'timestampValue': now},
            }
          });
    } catch (_) {}
  }

  /// للمدير فقط: كل المشتركين.
  Future<List<UserRow>?> users() async {
    if (!isAdmin) return null;
    final out = <UserRow>[];
    String? tok;
    try {
      do {
        final r = await _req('GET',
            '$_base/users?pageSize=300${tok != null ? '&pageToken=$tok' : ''}');
        if (r.statusCode != 200) return null;
        final j = jsonDecode(r.body) as Map<String, dynamic>;
        for (final d in (j['documents'] as List? ?? const [])) {
          final f = (d['fields'] as Map<String, dynamic>?) ?? {};
          DateTime? t(String k) {
            final v = f[k]?['timestampValue'] as String?;
            return v == null ? null : DateTime.tryParse(v)?.toLocal();
          }

          out.add(UserRow((f['email']?['stringValue'] as String?) ?? '—',
              t('created'), t('lastSeen')));
        }
        tok = j['nextPageToken'] as String?;
      } while (tok != null);
    } catch (_) {
      return null;
    }
    return out;
  }
}
