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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(children: [
              const Spacer(),
              IconButton(
                tooltip: 'الإعدادات',
                icon: const Icon(Icons.settings_outlined, color: kMuted),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('الإعدادات')),
                    body: const SettingsTab(),
                  ),
                )),
              ),
            ]),
            Center(
              child: Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: kTeal, borderRadius: BorderRadius.circular(22)),
                child: const Text('امت',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text('أوراق الأسئلة الامتحانية',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 6),
            const Text(
                'اكتب أسئلتك على الهاتف، وامتحاني يرتّبها لك في ورقة A4 جاهزة للطباعة.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: kMuted, height: 1.7)),
            const SizedBox(height: 16),
            BigButton(
              label: 'إنشاء جديد',
              icon: Icons.add,
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SubjectScreen(draft: s.newDraft()))),
            ),
            const SizedBox(height: 10),
            BigButton(
              label: 'مشاركة التطبيق',
              icon: Icons.share_outlined,
              outlined: true,
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(
                    text: 'امتحاني - اصنع ورقة أسئلة جاهزة للطباعة: $_appLink'));
                if (context.mounted) snack(context, 'تم نسخ رابط التطبيق.');
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'ابحث في مستنداتك: اسم المستند أو المادة',
              ),
            ),
            const SizedBox(height: 12),
            SegmentBar(
              labels: const ['آخر تعديل', 'تاريخ الإنشاء', 'الاسم'],
              index: _sort,
              onChanged: (i) => setState(() => _sort = i),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('مستنداتي',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text('${items.length} مستند',
                    style: const TextStyle(fontSize: 13, color: kMuted)),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const AppCard(
                child: Text('لا توجد مستندات بعد. اضغط "إنشاء جديد" للبدء.',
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
