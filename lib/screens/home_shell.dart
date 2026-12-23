import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'done_screen.dart';
import 'settings_tab.dart';
import 'subject_screen.dart';

const _appLink = 'https://amerhani.github.io/imtihani/';

/// الشاشة الرئيسية: إنشاء جديد، بحث، ترتيب، ومستنداتي.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _search = TextEditingController();
  int _sort = 0; // 0 آخر تعديل، 1 تاريخ الإنشاء، 2 الاسم

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _name(ExamDraft d) => '${d.titleText} ${d.subject}'.trim();

  List<ExamDraft> _items(AppState s) {
    final q = _search.text.trim();
    var l = s.papers
        .where((d) => q.isEmpty || _name(d).contains(q) || d.subject.contains(q))
        .toList();
    if (_sort == 1) {
      l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else if (_sort == 2) {
      l.sort((a, b) => _name(a).compareTo(_name(b)));
    }
    return l;
  }

  Future<void> _delete(AppState s, ExamDraft d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المستند؟'),
        content: Text('سيُحذف "${_name(d)}" نهائياً.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) await s.deletePaper(d.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = _items(s);
    void start(String? mode) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SubjectScreen(draft: s.newDraft(), mode: mode)));
    Widget quick(String label, IconData icon, VoidCallback on) => Expanded(
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            elevation: 2,
            shadowColor: const Color(0x331F4FA3),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: on,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                        color: kTealBg, shape: BoxShape.circle),
                    child: Icon(icon, color: kTeal),
                  ),
                  const SizedBox(height: 8),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ),
        );
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: kTeal,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.of(context).padding.top + 10, 20, 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('امتحاني',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'مشاركة التطبيق',
                    icon: const Icon(Icons.share_outlined, color: Colors.white),
                    onPressed: () async {
                      await Clipboard.setData(const ClipboardData(
                          text:
                              'امتحاني - اصنع ورقة أسئلة جاهزة للطباعة: $_appLink'));
                      if (context.mounted) snack(context, 'تم نسخ رابط التطبيق.');
                    },
                  ),
                  IconButton(
                    tooltip: 'الإعدادات',
                    icon: const Icon(Icons.settings_outlined,
                        color: Colors.white),
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('الإعدادات')),
                        body: const SettingsTab(),
                      ),
                    )),
                  ),
                ]),
                const SizedBox(height: 4),
                const Text('ماذا تريد أن تجهّز اليوم؟',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Transform.translate(
              offset: const Offset(0, -34),
              child: Row(children: [
                quick('ورقة فارغة', Icons.note_add_outlined,
                    () => start('blank')),
                const SizedBox(width: 10),
                quick('من قالب', Icons.auto_awesome_outlined,
                    () => start('template')),
                const SizedBox(width: 10),
                quick('استيراد ملف', Icons.upload_file_outlined,
                    () => start('import')),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'ابحث في أوراقك: الاسم أو المادة',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('أوراقي (${items.length})',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    PopupMenuButton<int>(
                      onSelected: (i) => setState(() => _sort = i),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 0, child: Text('آخر تعديل')),
                        PopupMenuItem(value: 1, child: Text('تاريخ الإنشاء')),
                        PopupMenuItem(value: 2, child: Text('الاسم')),
                      ],
                      child: Chip(
                        label: Text(
                            const ['آخر تعديل', 'تاريخ الإنشاء', 'الاسم'][_sort]),
                        avatar: const Icon(Icons.sort, size: 16),
                        backgroundColor: kTealBg,
                        side: BorderSide.none,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  const AppCard(
                    child: Text('لا توجد أوراق بعد. اختر طريقة من الأعلى للبدء.',
                        style: TextStyle(color: kMuted, height: 1.6)),
                  ),
                for (final d in items) ...[
                  _DocCard(
                    draft: d,
                    onOpen: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => DoneScreen(draft: d, isNew: false))),
                    onDelete: () => _delete(s, d),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocCard extends StatelessWidget {
  const _DocCard(
      {required this.draft, required this.onOpen, required this.onDelete});

  final ExamDraft draft;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final n = draft.count;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kLine),
          ),
          child: Row(children: [
            const IconBox(icon: Icons.description),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(draft.titleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('${draft.subject} · ورقة أسئلة · $n من الأسئلة',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: kMuted)),
                ],
              ),
            ),
            PopupMenuButton<int>(
              icon: const Icon(Icons.more_vert, color: kMuted),
              onSelected: (v) => v == 0 ? onOpen() : onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 0, child: Text('فتح')),
                PopupMenuItem(value: 1, child: Text('حذف')),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}
