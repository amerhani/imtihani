import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../cloud.dart';
import '../google_login.dart';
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
    final em = c.signedIn ? c.email : _email.text;
    final e = await c.auth(em, _pw.text, create: false);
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
          if (c.isAdminEmail && !c.isAdmin) ...[
            const Text(
                'لعرض إحصائيات المشتركين ادخل بكلمة سر المدير:',
                style: TextStyle(fontSize: 13, color: kMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: _pw,
              obscureText: true,
              textDirection: TextDirection.ltr,
              decoration:
                  const InputDecoration(labelText: 'كلمة سر المدير'),
            ),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child:
                    Text(_msg!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _busy ? null : () => _submit(c),
              icon: const Icon(Icons.lock_open),
              label: const Text('دخول المدير'),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: () async {
                await c.signOut();
              },
              child: const Text('تسجيل الخروج')),
        ] else ...[
          const Text('ادخل بإيميلك',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
              'اكتب إيميلك فقط، بدون كلمة سر. نستعمله لنعرف عدد مستخدمي التطبيق. إذا دخلت بنفس الإيميل من هاتف آخر أو حاسوب تُحسب مرة واحدة.',
              style: TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 16),
          if (googleLoginAvailable) ...[
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() {
                        _busy = true;
                        _msg = null;
                      });
                      String? e;
                      try {
                        final em = await pickGoogleEmail();
                        e = em == null ? '' : await c.join(em);
                      } on PlatformException catch (x) {
                        e = 'تعذّر الدخول بحساب Google (${x.code}). اكتب إيميلك يدوياً.';
                      }
                      if (!mounted) return;
                      setState(() {
                        _busy = false;
                        _msg = (e == null || e.isEmpty) ? null : e;
                      });
                      if (e == null && Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
              icon: const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              label: const Text('المتابعة بحساب Google'),
            ),
            const SizedBox(height: 12),
            const Text('أو اكتب إيميلك:',
                style: TextStyle(fontSize: 13, color: kMuted)),
            const SizedBox(height: 6),
          ],
          AutofillGroup(
            child: TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                  labelText: 'الإيميل',
                  hintText: 'name@gmail.com',
),
            ),
          ),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_msg!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() {
                      _busy = true;
                      _msg = null;
                    });
                    final e = await c.join(_email.text);
                    if (!mounted) return;
                    setState(() {
                      _busy = false;
                      _msg = e;
                    });
                    if (e == null && Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('متابعة'),
          ),
          const SizedBox(height: 24),
          ExpansionTile(
            title: const Text('دخول المدير', style: TextStyle(fontSize: 14)),
            children: [
              TextField(
                controller: _pw,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                    labelText: 'كلمة سر المدير (مع الإيميل أعلاه)'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy ? null : () => _submit(c),
                child: const Text('دخول المدير'),
              ),
            ],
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
                      'تعذّر جلب البيانات. تأكد من الإنترنت، ثم اخرج وادخل من جديد بكلمة سر المدير.',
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
