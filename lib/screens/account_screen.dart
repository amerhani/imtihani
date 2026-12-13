import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../cloud.dart';
import '../theme.dart';

/// الحساب: دخول أو إنشاء حساب بالإيميل، وللمدير إحصائيات المشتركين.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _create = false;
  bool _busy = false;
  String? _msg;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit(Cloud c) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final e = await c.auth(_email.text, _pw.text, create: _create);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<Cloud>();
    return Scaffold(
      appBar: AppBar(title: const Text('الحساب')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (c.signedIn) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: kTealBg, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Icon(Icons.verified_user_outlined, color: kTeal),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(c.email,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16))),
            ]),
          ),
          const SizedBox(height: 12),
          if (c.isAdmin)
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StatsScreen())),
              icon: const Icon(Icons.insights),
              label: const Text('إحصائيات المشتركين'),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: () async {
                await c.signOut();
              },
              child: const Text('تسجيل الخروج')),
        ] else ...[
          Text(_create ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('الحساب اختياري، ويساعدنا نعرف عدد مستخدمي التطبيق.',
              style: TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'الإيميل'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _pw,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'كلمة السر'),
          ),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_msg!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _busy ? null : () => _submit(c),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_create ? 'إنشاء الحساب' : 'دخول'),
          ),
          TextButton(
              onPressed: () => setState(() => _create = !_create),
              child: Text(_create
                  ? 'عندي حساب، أريد الدخول'
                  : 'ليس عندي حساب، إنشاء حساب')),
          if (!_create)
            TextButton(
              onPressed: () async {
                final m = await c.resetPassword(_email.text);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(m ?? 'أرسلنا رابط إعادة تعيين كلمة السر لإيميلك.')));
              },
              child: const Text('نسيت كلمة السر؟ (اكتب الإيميل أولاً)'),
            ),
        ],
      ]),
    );
  }
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<UserRow>? _rows;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await context.read<Cloud>().users();
    if (!mounted) return;
    setState(() {
      _rows = r;
      _loading = false;
    });
  }

  String _d(DateTime? t) => t == null
      ? '—'
      : '${t.year}/${t.month.toString().padLeft(2, '0')}/${t.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final now = DateTime.now();
    int active(int days) => rows == null
        ? 0
        : rows
            .where((u) =>
                u.lastSeen != null &&
                now.difference(u.lastSeen!).inHours < days * 24)
            .length;
    Widget stat(String l, int n) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: kTealBg, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text('$n',
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w900, color: kTeal)),
              Text(l, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('إحصائيات المشتركين')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : rows == null
              ? const Center(
                  child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'تعذّر جلب البيانات. تأكد من قواعد Firestore وإيميل المدير.',
                      textAlign: TextAlign.center),
                ))
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      stat('المشتركون', rows.length),
                      stat('نشط اليوم', active(1)),
                      stat('هذا الأسبوع', active(7)),
                      stat('هذا الشهر', active(30)),
                    ]),
                  ),
                  Expanded(
                    child: ListView(children: [
                      for (final u in (List<UserRow>.of(rows)
                        ..sort((a, b) => (b.lastSeen ?? DateTime(2000))
                            .compareTo(a.lastSeen ?? DateTime(2000)))))
                        ListTile(
                          title: Text(u.email,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.right),
                          subtitle: Text(
                              'سجّل: ${_d(u.created)} · آخر نشاط: ${_d(u.lastSeen)}',
                              style: const TextStyle(fontSize: 12)),
                        ),
                    ]),
                  ),
                ]),
    );
  }
}
