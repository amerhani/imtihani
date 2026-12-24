import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/equation_editor.dart';
import '../widgets/math_pad.dart';
import '../widgets/verse_picker.dart';
import '../quran.dart';
import 'design_screen.dart';
import 'done_screen.dart';
import 'info_screen.dart';
import 'preview_screen.dart';
import 'question_editor.dart';

const _markPresets = [1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30];

/// محرر الأسئلة: كل الأسئلة وفروعها وفقراتها في شاشة واحدة (بطاقات).
class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.draft, this.editing = false});

  final ExamDraft draft;

  /// true عند فتحه من ورقة محفوظة: السهم يرجع بدل الانتقال للتصدير.
  final bool editing;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  ExamDraft get d => widget.draft;
  late final AppState _st;
  Timer? _timer;
  bool _dirty = false;
  final Set<Branch> _wordsOpen = {};
  final _scroll = ScrollController();
  int _cur = 0;
  final _mode = ScriptMode();
  final Map<String, TextEditingController> _ctls = {};
  final Map<String, FocusNode> _fns = {};
  final Map<Branch, String> _lastItem = {};
  Question? _activeQ;
  Branch? _activeB;

  TextEditingController _ctl(Question p) => _ctls.putIfAbsent(p.id, () {
        final c = StyledController(text: p.text);
        c.addListener(() {
          if (p.text != c.text) {
            p.text = c.text;
            _touch();
          }
        });
        return c;
      });

  FocusNode _fn(Question p, Branch b) => _fns.putIfAbsent(p.id, () {
        final f = FocusNode();
        f.addListener(() {
          if (!mounted) return;
          if (f.hasFocus) {
            _lastItem[b] = p.id;
            setState(() {
              _activeQ = p;
              _activeB = b;
            });
          }
          // عند فقدان التركيز لا نخفي شريط التنسيق: لمس أزراره يغلق الكيبورد
          // فيتحرك التخطيط، وكان إخفاؤه يلغي اللمسة قبل أن تنفَّذ.
        });
        return f;
      });

  Future<void> _pickImageFor(Question p) async {
    final src = await askImageSource(context);
    if (src == null || !mounted) return;
    try {
      final x = await ImagePicker()
          .pickImage(source: src, maxWidth: 800, maxHeight: 800, imageQuality: 75);
      if (x == null || !mounted) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 600000) {
        snack(context, 'الصورة كبيرة. اختر صورة أصغر.');
        return;
      }
      setState(() => p.image = base64Encode(bytes));
      _touch();
    } catch (e) {
      if (mounted) snack(context, 'تعذّر فتح الصورة: $e');
    }
  }

  /// نافذة صغيرة لخيارات الجدول فقط: صفوف وأعمدة وخلايا، ثم إضافة والرجوع للكتابة.
  Future<void> _tableFor(Question p, Branch b, {required bool compare}) async {
    final init = p.table ??
        (compare
            ? [
                ['الأول', 'الثاني'],
                ['', ''],
                ['', ''],
                ['', ''],
              ]
            : [
                ['', '', ''],
                ['', '', ''],
                ['', '', ''],
              ]);
    final grid = [
      for (final r in init) [for (final c in r) TextEditingController(text: c)],
    ];
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        void addRow() => set(() => grid.add([
              for (var i = 0; i < grid.first.length; i++)
                TextEditingController()
            ]));
        void delRow() {
          if (grid.length > 1) set(() => grid.removeLast().forEach((c) => c.dispose()));
        }

        void addCol() => set(() {
              for (final r in grid) {
                r.add(TextEditingController());
              }
            });
        void delCol() {
          if (grid.first.length > 1) {
            set(() {
              for (final r in grid) {
                r.removeLast().dispose();
              }
            });
          }
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
              20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(compare ? 'جدول مقارنة' : 'جدول',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 10),
                  child: Text(
                      'الصف الأول رؤوس الأعمدة. الخلية الفارغة يملؤها الطالب.',
                      style: TextStyle(fontSize: 13, color: kMuted)),
                ),
              ),
              for (final r in grid)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    for (final c in r)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: TextField(
                            controller: c,
                            decoration: const InputDecoration(isDense: true),
                          ),
                        ),
                      ),
                  ]),
                ),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: [
                _small('صف', Icons.add, addRow),
                _small('صف', Icons.remove, delRow),
                _small('عمود', Icons.add, addCol),
                _small('عمود', Icons.remove, delCol),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, 'del'),
                      child: Text(p.table == null ? 'إلغاء' : 'حذف الجدول')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, 'ok'),
                      child: Text(p.table == null ? 'إضافة' : 'حفظ')),
                ),
              ]),
            ]),
          ),
        );
      }),
    );
    if (res == 'ok') {
      setState(() => p.table = [
            for (final r in grid) [for (final c in r) c.text],
          ]);
      _touch();
    } else if (res == 'del' && p.table != null) {
      setState(() => p.table = null);
      _touch();
    }
    for (final r in grid) {
      for (final c in r) {
        c.dispose();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _st = context.read<AppState>();
    _last = _snap();
  }

  // ---- تراجع / إعادة ----
  final List<String> _undo = [];
  final List<String> _redo = [];
  String _last = '';
  bool _saving = false;
  final List<Object> _graveyard = [];

  String _snap() => jsonEncode([for (final q in d.questions) q.toJson()]);

  void _record() {
    final now = _snap();
    if (now == _last) return;
    _undo.add(_last);
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
    _last = now;
    if (mounted) setState(() {});
  }

  void _restore(String snap) {
    FocusManager.instance.primaryFocus?.unfocus();
    final list = (jsonDecode(snap) as List)
        .map((e) => ExamQuestion.fromJson(e as Map<String, dynamic>))
        .toList();
    _graveyard
      ..addAll(_ctls.values)
      ..addAll(_fns.values);
    _ctls.clear();
    _fns.clear();
    _lastItem.clear();
    _wordsOpen.clear();
    setState(() {
      d.questions = list;
      _last = snap;
    });
    _touch();
  }

  void _doUndo() {
    if (_undo.isEmpty) return;
    _record();
    if (_undo.isEmpty) return;
    _redo.add(_snap());
    _restore(_undo.removeLast());
  }

  void _doRedo() {
    if (_redo.isEmpty) return;
    _undo.add(_snap());
    _restore(_redo.removeLast());
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_dirty) _st.savePaper(d);
    _scroll.dispose();
    _mode.dispose();
    for (final c in _ctls.values) {
      c.dispose();
    }
    for (final f in _fns.values) {
      f.dispose();
    }
    for (final o in _graveyard) {
      if (o is TextEditingController) o.dispose();
      if (o is FocusNode) o.dispose();
    }
    super.dispose();
  }

  /// يُستدعى بعد كل تعديل: حفظ تلقائي بعد لحظة.
  void _touch({bool rebuild = false}) {
    _dirty = true;
    if (!_saving && mounted) setState(() => _saving = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 700), () {
      _dirty = false;
      _st.savePaper(d);
      _record();
      if (mounted) setState(() => _saving = false);
    });
    if (rebuild) setState(() {});
  }

  int get _sum => d.questions.fold<int>(0, (a, q) => a + q.marks);

  void _syncTotal() {
    final s = _sum;
    if (s > 0) d.totalMarks = s;
  }

  bool get _ltr => d.isEn;

  Future<void> _pickMarks(Branch b) async {
    final custom = TextEditingController(
        text: b.marks > 0 && !_markPresets.contains(b.marks) ? '${b.marks}' : '');
    final v = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text('الدرجة',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in _markPresets)
              Pill(
                  label: '$m',
                  selected: b.marks == m,
                  onTap: () => Navigator.pop(ctx, m)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: custom,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'درجة أخرى'),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                final n = int.tryParse(custom.text.trim());
                if (n != null && n >= 0) Navigator.pop(ctx, n);
              },
              child: const Text('حفظ'),
            ),
          ]),
          const SizedBox(height: 8),
          TextButton(
              onPressed: () => Navigator.pop(ctx, 0),
              child: const Text('بلا درجة')),
        ]),
      ),
    );
    if (v == null) return;
    setState(() {
      b.marks = v;
      d.autoMarks = false;
      _syncTotal();
    });
    _touch();
  }

  Question _blank(Branch b) => Question(
      id: newId(), text: '', type: b.type, subject: d.subject);

  Future<void> _addItem(Branch b) async {
    if (b.type == QType.mcq || b.type == QType.trueFalse) {
      await _openFull(b, null);
      return;
    }
    setState(() => b.picked.add(_blank(b)));
    _touch();
  }

  Future<void> _openFull(Branch b, Question? q) async {
    final r = await showQuestionEditor(context,
        existing: q, type: b.type, subject: d.subject, ltr: d.isEn);
    if (r == null || !mounted) return;
    setState(() {
      final i = b.picked.indexWhere((p) => p.id == r.question.id);
      if (i >= 0) {
        final o = b.picked[i];
        final n = r.question;
        o
          ..text = n.text
          ..type = n.type
          ..subject = n.subject
          ..options = n.options
          ..correct = n.correct
          ..answer = n.answer
          ..image = n.image
          ..table = n.table;
        final c = _ctls[o.id];
        if (c != null && c.text != o.text) c.text = o.text;
      } else {
        b.picked.add(r.question);
      }
    });
    _touch();
  }

  Future<void> _addQuestion() async {
    final t = await showModalBottomSheet<QType>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('أضف إلى الورقة',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.25,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final t in kPickableTypes)
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, t),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: kInk,
                        side: const BorderSide(color: kLine),
                        padding: const EdgeInsets.all(6),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    child: Text(_short(t),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
    if (t == null) return;
    setState(() {
      d.questions.add(ExamQuestion(branches: [Branch(type: t)]));
      _cur = d.questions.length - 1;
      _activeQ = null;
      _activeB = null;
    });
    _touch();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  /// يضيف معادلة (رياضية أو كيميائية) كنقطة جديدة في الفرع.
  Future<void> _addEquation(int qi, Branch b, bool chem) async {
    final r = await showEquationEditor(context, chem: chem);
    if (r == null || !mounted) return;
    setState(() {
      Question? tgt;
      if (b.picked.isNotEmpty && b.picked.last.text.trim().isEmpty) {
        tgt = b.picked.last;
      }
      if (tgt == null) {
        tgt = _blank(b);
        b.picked.add(tgt);
      }
      tgt.text = r;
      final c = _ctls[tgt.id];
      if (c != null) c.text = r;
    });
    _touch();
  }

  /// فرع جديد (أو تحويل الفرع الفارغ) بنوع معيّن.
  void _branchOfType(int qi, Branch cur, QType t) {
    final q = d.questions[qi];
    setState(() {
      final empty = cur.picked.every((p) => p.text.trim().isEmpty);
      if (empty && cur.type != QType.mcq && cur.type != QType.trueFalse) {
        d.setBranchType(qi, q.branches.indexOf(cur), t);
      } else {
        q.branches.add(Branch(type: t));
      }
    });
    _touch();
  }

  Future<void> _addToQuestion(int qi, Branch b) async {
    final items = <(String, IconData, String)>[
      ('فرع', Icons.format_list_bulleted, 'branch'),
      ('نقطة', Icons.looks_one_outlined, 'item'),
      ('نص / قطعة', Icons.notes, 'passage'),
      ('أبيات', Icons.history_edu, 'poem'),
      ('أسطر إجابة', Icons.dehaze, 'lines'),
      ('خيارات', Icons.checklist, 'mcq'),
      ('معادلة', Icons.functions, 'eq'),
      ('معادلة كيميائية', Icons.science_outlined, 'chem'),
      ('جدول / مقارنة', Icons.table_chart_outlined, 'table'),
      ('آية / حديث', Icons.menu_book, 'verse'),
      ('صورة', Icons.image_outlined, 'image'),
      ('مطابقة', Icons.compare_arrows, 'match'),
    ];
    final k = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('أضف إلى السؤال',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.15,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final it in items)
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, it.$3),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: kInk,
                        side: const BorderSide(color: kLine),
                        padding: const EdgeInsets.all(4),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(it.$2, color: kTeal),
                          const SizedBox(height: 4),
                          Text(it.$1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                        ]),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
    if (k == null || !mounted) return;
    await _applyAction(k, qi, b);
  }

  Future<void> _applyAction(String k, int qi, Branch b) async {
    final tgt = b.picked.isNotEmpty ? b.picked.last : null;
    switch (k) {
      case 'branch':
        setState(() => d.setBranchCount(qi, d.questions[qi].branches.length + 1));
        if (!d.autoMarks) _syncTotal();
        _touch();
        break;
      case 'item':
        await _addItem(b);
        break;
      case 'lines':
        await _lines(b);
        break;
      case 'eq':
        await _addEquation(qi, b, false);
        break;
      case 'chem':
        await _addEquation(qi, b, true);
        break;
      case 'table':
        if (tgt != null) {
          await _tableFor(tgt, b, compare: false);
        } else {
          _needItem();
        }
        break;
      case 'image':
        if (tgt != null) {
          await _pickImageFor(tgt);
        } else {
          _needItem();
        }
        break;
      case 'mcq':
        _branchOfType(qi, b, QType.mcq);
        break;
      case 'passage':
        _branchOfType(qi, b, QType.passage);
        break;
      case 'poem':
        _branchOfType(qi, b, QType.poem);
        break;
      case 'verse':
        _branchOfType(qi, b, QType.verse);
        break;
      case 'match':
        _branchOfType(qi, b, QType.match);
        break;
    }
  }

  final Map<String, int> _refVer = {};

  Future<void> _pickVerse(Question p) async {
    await Quran.instance.load();
    if (!mounted) return;
    final res = await showModalBottomSheet<List<AyahHit>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const VersePicker(),
    );
    if (res == null || res.isEmpty || !mounted) return;
    final first = res.first;
    final same = res.every((e) => e.surah == first.surah);
    final ref = same
        ? 'سورة ${first.surahName}: ${first.ayah + 1}${res.length > 1 ? '-${res.last.ayah + 1}' : ''}'
        : res.map((e) => '${e.surahName}: ${e.ayah + 1}').join('، ');
    final text = res.map((e) => e.text).join(' ');
    setState(() {
      p.text = text;
      p.answer = ref;
      _refVer[p.id] = (_refVer[p.id] ?? 0) + 1;
      final c = _ctls[p.id];
      if (c != null) c.text = text;
    });
    _touch();
  }

  // ---- شريط التنسيق فوق الكيبورد ----
  bool _harakat = false;

  TextEditingController? get _actC =>
      _activeQ == null ? null : _ctls[_activeQ!.id];

  /// إغلاق شريط التنسيق والعودة لشريط الإدراج.
  void _dismissFmt() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _activeQ = null;
      _activeB = null;
    });
  }

  /// يعيد التركيز لحقل النص بعد تنفيذ أمر من الشريط (يعيد الكيبورد).
  void _refocus() {
    final q = _activeQ;
    final b = _activeB;
    if (q == null || b == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _activeQ == q) _fn(q, b).requestFocus();
    });
  }

  void _wrapSel(String l, String r) {
    final c = _actC;
    if (c == null) return;
    final t = c.text;
    final sel = c.selection;
    final a = sel.isValid ? sel.start : t.length;
    final e = sel.isValid ? sel.end : t.length;
    final mid = t.substring(a, e);
    c.value = TextEditingValue(
      text: t.replaceRange(a, e, '$l$mid$r'),
      selection: mid.isEmpty
          ? TextSelection.collapsed(offset: a + l.length)
          : TextSelection(
              baseOffset: a + l.length, extentOffset: a + l.length + mid.length),
    );
    _refocus();
  }

  void _putAt(TextEditingController? c, String s) {
    if (c == null) return;
    final t = c.text;
    final sel = c.selection;
    final a = sel.isValid ? sel.start : t.length;
    final e = sel.isValid ? sel.end : t.length;
    c.value = TextEditingValue(
      text: t.replaceRange(a, e, s),
      selection: TextSelection.collapsed(offset: a + s.length),
    );
    _refocus();
  }

  double get _basePt {
    final st = context.read<AppState>();
    return st.paperFontPt + d.design.fontAdj;
  }

  /// حجم الخط عند المؤشر أو التحديد (الأساسي إن لم يوجد حجم مخصص).
  double _sizeAt(TextEditingController c) {
    final t = c.text;
    final sel = c.selection;
    final a = sel.isValid ? sel.start : t.length;
    for (final m in StyledController.sizeRe.allMatches(t)) {
      if (a >= m.start && a <= m.end) return double.parse(m.group(1)!);
    }
    return _basePt;
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// يغيّر حجم الجزء المحدد (أو الكلمة عند المؤشر) إلى [n] نقطة، كما في Word.
  void _setSize(double n, {TextEditingController? ctl, bool whole = false}) {
    _setSizeRaw(n, ctl: ctl, whole: whole);
    if (ctl == null) _refocus();
  }

  void _setSizeRaw(double n, {TextEditingController? ctl, bool whole = false}) {
    final c = ctl ?? _actC;
    if (c == null) return;
    n = n.clamp(6, 48).toDouble();
    final t = c.text;
    var a = c.selection.isValid ? c.selection.start : t.length;
    var e = c.selection.isValid ? c.selection.end : t.length;
    if (whole && a == e) {
      a = 0;
      e = t.length;
      if (e == 0) return;
    }
    final spans = StyledController.sizeRe.allMatches(t).toList();
    // مؤشر بلا تحديد: نغيّر الجزء الذي هو فيه، أو الكلمة الحالية.
    if (a == e) {
      for (final m in spans) {
        if (a >= m.start && a <= m.end) {
          final nt = t.replaceRange(m.start, m.end, '[[${_fmtNum(n)}:${m.group(2)}]]');
          c.value = TextEditingValue(
              text: nt, selection: TextSelection.collapsed(offset: a));
          return;
        }
      }
      var ws = a, we = a;
      while (ws > 0 && !' \n'.contains(t[ws - 1]) && !t.substring(0, ws).endsWith(']]')) {
        ws--;
      }
      while (we < t.length && !' \n'.contains(t[we])) {
        we++;
      }
      if (ws == we) return;
      a = ws;
      e = we;
    }
    // تحديد داخل جزء واحد بحجم مخصص: نقسمه.
    for (final m in spans) {
      if (a >= m.start && e <= m.end) {
        final inner = m.group(2)!;
        final off = m.start + '[[${m.group(1)}:'.length;
        final ia = (a - off).clamp(0, inner.length);
        final ie = (e - off).clamp(0, inner.length);
        final old = m.group(1)!;
        String part(String x, String sz) => x.isEmpty ? '' : '[[$sz:$x]]';
        final rep = part(inner.substring(0, ia), old) +
            part(inner.substring(ia, ie), _fmtNum(n)) +
            part(inner.substring(ie), old);
        final head = t.substring(0, m.start);
        c.value = TextEditingValue(
            text: head + rep + t.substring(m.end),
            selection: TextSelection.collapsed(offset: head.length + rep.length));
        return;
      }
    }
    // تحديد يلامس أجزاءً أخرى: نوسّعه ليشملها كاملة ثم نوحّد حجمها.
    for (final m in spans) {
      if (m.start < e && m.end > a) {
        if (m.start < a) a = m.start;
        if (m.end > e) e = m.end;
      }
    }
    final mid = t.substring(a, e).replaceAllMapped(StyledController.sizeRe, (m) => m.group(2)!);
    final rep = '[[${_fmtNum(n)}:$mid]]';
    c.value = TextEditingValue(
        text: t.replaceRange(a, e, rep),
        selection: TextSelection.collapsed(offset: a + rep.length));
  }

  /// زر «حجم الخط» في أدوات الفرع: يعرض الأرقام ويطبّق على التحديد، أو على الفقرة كلها.
  Future<void> _sizePicker(Branch b) async {
    if (b.picked.isEmpty) {
      snack(context, 'اكتب فقرة أولاً.');
      return;
    }
    final tq = b.picked.firstWhere((x) => x.id == _lastItem[b],
        orElse: () => b.picked.last);
    final c = _ctls[tq.id];
    if (c == null) return;
    final cur = _sizeAt(c);
    const sizes = [8, 9, 10, 11, 12, 13, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40];
    final hasSel = c.selection.isValid && c.selection.start != c.selection.end;
    final r = await showModalBottomSheet<double>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('حجم الخط',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                hasSel
                    ? 'يطبّق على النص المحدد.'
                    : 'يطبّق على نص الفقرة كلها (حدّد كلمة أولاً لتغيير جزء منها).',
                style: const TextStyle(fontSize: 13, color: kMuted)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final n in sizes)
                ChoiceChip(
                  label: Text('$n',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  selected: cur.round() == n,
                  onSelected: (_) => Navigator.pop(ctx, n.toDouble()),
                ),
            ]),
          ]),
        ),
      ),
    );
    if (r != null) _setSize(r, ctl: c, whole: true);
  }

  Widget _sizeCtl() {
    final c = _actC;
    if (c == null) return const SizedBox();
    return ListenableBuilder(
      listenable: c,
      builder: (_, __) {
        final v = _sizeAt(c);
        Widget b(IconData i, double dv) => InkWell(
              onTap: () => _setSize(v + dv),
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                  width: 40,
                  height: 34,
                  child: Icon(i, size: 20, color: kTeal)),
            );
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
          decoration: BoxDecoration(
              color: kTealBg, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            b(Icons.remove, -1),
            InkWell(
              onTap: () async {
                final r = await showDialog<double>(
                    context: context,
                    builder: (ctx) {
                      final tc = TextEditingController(text: _fmtNum(v));
                      return AlertDialog(
                        title: const Text('حجم الخط (نقطة)'),
                        content: TextField(
                            controller: tc,
                            autofocus: true,
                            keyboardType: TextInputType.number),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('إلغاء')),
                          FilledButton(
                              onPressed: () => Navigator.pop(
                                  ctx, double.tryParse(tc.text.trim())),
                              child: const Text('تطبيق')),
                        ],
                      );
                    });
                if (r != null) _setSize(r);
              },
              child: SizedBox(
                  width: 34,
                  child: Center(
                      child: Text(_fmtNum(v),
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: kTeal)))),
            ),
            b(Icons.add, 1),
          ]),
        );
      },
    );
  }

  Future<void> _inlineEq(bool chem) async {
    final c = _actC;
    final r = await showEquationEditor(context, chem: chem, inline: true);
    if (r != null && mounted) _putAt(c, r);
  }

  Widget _fmtBtn(String label, VoidCallback on, {bool strong = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: on,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: kTealBg, borderRadius: BorderRadius.circular(10)),
            child: Text(label,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: strong ? FontWeight.w900 : FontWeight.w700,
                    color: kTeal)),
          ),
        ),
      );

  Widget _fmtBar() {
    const marks = ['َ', 'ُ', 'ِ', 'ّ', 'ْ', 'ً', 'ٌ', 'ٍ', 'ٰ'];
    return ExcludeFocus(
      child: Material(
        color: Colors.white,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_harakat)
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: [
                  for (final m in marks)
                    _fmtBtn('ـ$m', () => _putAt(_actC, m), strong: true),
                ],
              ),
            ),
          Container(
            height: 46,
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: kLine))),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              children: [
                _fmtBtn('✕ إغلاق', _dismissFmt),
                _sizeCtl(),
                _fmtBtn('∫ معادلة', () => _inlineEq(false), strong: true),
                _fmtBtn('H₂O كيمياء', () => _inlineEq(true), strong: true),
                _fmtBtn('B غامق', () => _wrapSel('**', '**'), strong: true),
                _fmtBtn('U خط تحته', () => _wrapSel('__', '__')),
                _fmtBtn(_harakat ? 'إخفاء التشكيل' : 'تشكيل',
                    () => setState(() => _harakat = !_harakat)),
                _fmtBtn('فراغ ....', () => _putAt(_actC, '............')),
                _fmtBtn('﴿ آية ﴾', () => _wrapSel('﴿', '﴾')),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  bool _unnumbered(QType t) =>
      t == QType.free || t == QType.poem || t == QType.passage || t == QType.verse;

  String _short(QType t) {
    switch (t) {
      case QType.mcq:
        return 'اختيار من متعدد';
      case QType.trueFalse:
        return 'صح / خطأ';
      case QType.fillBlank:
        return 'أكمل الفراغ';
      case QType.explain:
        return 'علّل / اشرح';
      case QType.problem:
        return 'مسألة';
      case QType.free:
        return 'نص حر بلا ترقيم';
      case QType.poem:
        return 'أبيات شعر';
      case QType.passage:
        return 'نص / قطعة';
      case QType.verse:
        return 'آية / حديث';
      case QType.match:
        return 'مطابقة';
    }
  }

  void _menu(int qi, String v) {
    final qs = d.questions;
    setState(() {
      if (v == 'del') {
        if (qs.length > 1) qs.removeAt(qi);
      } else if (v == 'up' && qi > 0) {
        qs.insert(qi - 1, qs.removeAt(qi));
      } else if (v == 'down' && qi < qs.length - 1) {
        qs.insert(qi + 1, qs.removeAt(qi));
      } else if (v == 'dup') {
        final copy = ExamQuestion.fromJson(qs[qi].toJson());
        for (final b in copy.branches) {
          b.picked = [
            for (final p in b.picked)
              Question.fromJson({...p.toJson(), 'id': newId()}),
          ];
        }
        qs.insert(qi + 1, copy);
      }
      if (!d.autoMarks) _syncTotal();
    });
    _touch();
  }

  Future<void> _lines(Branch b) async {
    var n = b.lineCount;
    final r = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('أسطر الإجابة تحت كل فقرة'),
          content: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                onPressed: n > 0 ? () => set(() => n--) : null,
                icon: const Icon(Icons.remove_circle_outline)),
            Text('$n',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            IconButton(
                onPressed: n < 12 ? () => set(() => n++) : null,
                icon: const Icon(Icons.add_circle_outline)),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, n),
                child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (r == null) return;
    setState(() => b.lines = r);
    _touch();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r == 0
            ? 'لن تُترك أسطر إجابة تحت فقرات هذا الفرع'
            : 'سيُترك $r ${r == 1 ? 'سطر' : (r == 2 ? 'سطران' : 'أسطر')} للإجابة تحت كل فقرة. اضغط «معاينة» لرؤيتها.')));
  }

  void _needItem() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اكتب نقطة في هذا الفرع أولاً، ثم أضف إليها الجدول أو الصورة')));
  }

  Future<void> _changeType(int qi, int bi) async {
    final t = await showModalBottomSheet<QType>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final t in kPickableTypes)
            ListTile(
              title: Text(t.label),
              trailing: d.questions[qi].branches[bi].type == t
                  ? const Icon(Icons.check, color: kTeal)
                  : null,
              onTap: () => Navigator.pop(ctx, t),
            ),
        ]),
      ),
    );
    if (t == null) return;
    setState(() => d.setBranchType(qi, bi, t));
    _touch();
  }

  Widget _barBtn(String label, IconData icon, bool filled, VoidCallback on) {
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Text(label,
            maxLines: 1,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ]),
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    const size = Size.fromHeight(52);
    return filled
        ? FilledButton(
            onPressed: on,
            style: FilledButton.styleFrom(
                minimumSize: size,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: shape),
            child: child)
        : OutlinedButton(
            onPressed: on,
            style: OutlinedButton.styleFrom(
                minimumSize: size,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                foregroundColor: kTeal,
                side: const BorderSide(color: kTeal, width: 1.5),
                shape: shape),
            child: child);
  }

  Widget _marksChip(Branch b) => ActionChip(
        label: Text(b.marks > 0 ? marksLabel(b.marks) : '+ درجة',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () => _pickMarks(b),
        backgroundColor: b.marks > 0 ? kTealBg : Colors.white,
        side: const BorderSide(color: kLine),
      );

  Widget _small(String label, IconData icon, VoidCallback on) => ActionChip(
        avatar: Icon(icon, size: 16, color: kTeal),
        label: Text(label, style: const TextStyle(fontSize: 13)),
        onPressed: on,
        backgroundColor: kTealBg,
        side: BorderSide.none,
      );

  Widget _branch(int qi, int bi) {
    final q = d.questions[qi];
    final b = q.branches[bi];
    final multi = q.hasBranches;
    if (b.picked.isEmpty &&
        b.type != QType.mcq &&
        b.type != QType.trueFalse) {
      b.picked.add(_blank(b));
    }
    final dir = _ltr ? TextDirection.ltr : TextDirection.rtl;
    final showWords = b.words.isNotEmpty || _wordsOpen.contains(b);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: kTealBg,
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (multi)
            Container(
              margin: const EdgeInsetsDirectional.only(end: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: kTeal, borderRadius: BorderRadius.circular(8)),
              child: Text(_ltr ? String.fromCharCode(65 + bi) : branchLetter(bi),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          if (multi) _marksChip(b),
          const Spacer(),
          ActionChip(
            label: Text(_short(b.type), style: const TextStyle(fontSize: 12)),
            onPressed: () => _changeType(qi, bi),
            backgroundColor: Colors.white,
            side: const BorderSide(color: kLine),
          ),
          if (multi)
            IconButton(
              tooltip: 'حذف الفرع',
              icon: const Icon(Icons.close, size: 20, color: kMuted),
              onPressed: () {
                setState(() => d.removeBranch(qi, bi));
                _touch();
              },
            ),
        ]),
        const SizedBox(height: 6),
        if (b.type != QType.free)
        TextFormField(
          key: ValueKey('ins-${identityHashCode(b)}'),
          initialValue: b.instruction,
          textDirection: dir,
          onChanged: (v) {
            b.instruction = v;
            _touch();
          },
          decoration: InputDecoration(
              labelText: 'صيغة الفرع (اختياري)',
              hintText: _ltr
                  ? b.type.instructionEn(b.picked.length)
                  : b.type.instruction(b.picked.length),
              isDense: true),
        ),
        if (b.picked.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('اضغط "نقطة" لكتابة السؤال.',
                style: TextStyle(fontSize: 13, color: kMuted)),
          ),
        if (showWords) ...[
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey('words-${identityHashCode(b)}'),
            initialValue: b.words,
            textDirection: dir,
            onChanged: (v) {
              b.words = v;
              _touch();
            },
            decoration: const InputDecoration(
                hintText: 'الكلمات المعطاة (تفصل بينها فاصلة)', isDense: true),
          ),
        ],
        for (var i = 0; i < b.picked.length; i++) _item(b, i, dir),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          _small('نقطة', Icons.add, () => _addItem(b)),
          _small('معادلة', Icons.functions, () => _addEquation(qi, b, false)),
          _small('المزيد', Icons.more_horiz, () => _addToQuestion(qi, b)),
          _small('فرع', Icons.add, () {
            setState(() => d.setBranchCount(qi, q.branches.length + 1));
            if (!d.autoMarks) _syncTotal();
            _touch();
          }),
          _small(b.lines != null && b.lines! > 0 ? 'أسطر إجابة (${b.lines})' : 'أسطر إجابة', Icons.notes, () => _lines(b)),
          _small('حجم الخط', Icons.format_size, () => _sizePicker(b)),
          _small('كلمات', Icons.menu_book_outlined, () {
            setState(() => showWords && b.words.isEmpty
                ? _wordsOpen.remove(b)
                : _wordsOpen.add(b));
          }),
        ]),
        if (b.picked.isNotEmpty) ...[
          const SizedBox(height: 8),
          Builder(builder: (_) {
            final tq = b.picked.firstWhere((x) => x.id == _lastItem[b],
                orElse: () => b.picked.last);
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: MathPad(
                target: () => _ctls[tq.id],
                mode: _mode,
                imageSet: tq.image != null,
                onImage: () => _pickImageFor(tq),
                onTable: () => _tableFor(tq, b, compare: false),
                onCompare: () => _tableFor(tq, b, compare: true),
              ),
            );
          }),
        ],
      ]),
    );
  }

  Widget _item(Branch b, int i, TextDirection dir) {
    final p = b.picked[i];
    final isMcq = p.type == QType.mcq;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, left: 6, right: 6),
          child: Text(_unnumbered(b.type) ? '•' : '${i + 1}.',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: kMuted)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _ctl(p),
              focusNode: _fn(p, b),
              inputFormatters: [ScriptFormatter(_mode)],
              textDirection: dir,
              minLines: 1,
              maxLines: 6,
              style: b.type == QType.verse
                  ? const TextStyle(fontFamily: 'Amiri', fontSize: 21, height: 1.8)
                  : null,
              decoration: InputDecoration(
                  hintText: b.type == QType.fillBlank
                      ? 'اكتب الجملة ...... (النقاط للفراغ)'
                      : b.type == QType.poem
                          ? 'اكتب صدر البيت، ثم سطراً جديداً للعجز'
                          : b.type == QType.match
                          ? 'العمود أ، ثم سطر جديد للعمود ب'
                          : b.type == QType.passage
                              ? 'الصق أو اكتب النص / القطعة هنا...'
                              : b.type == QType.verse
                                  ? 'اكتب نص الآية مشكولاً كما في المصحف'
                                  : b.type == QType.free
                          ? 'اكتب السؤال أو النص هنا...'
                          : 'اكتب نص السؤال...',
                  isDense: true),
            ),
            if (b.type == QType.verse)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: OutlinedButton.icon(
                  onPressed: () => _pickVerse(p),
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('اختيار آية من القرآن الكريم'),
                ),
              ),
            if (b.type == QType.verse)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: TextFormField(
                  key: ValueKey('ref-${p.id}-${_refVer[p.id] ?? 0}'),
                  initialValue: p.answer,
                  textDirection: dir,
                  onChanged: (v) {
                    p.answer = v;
                    _touch();
                  },
                  decoration: const InputDecoration(
                      hintText: 'المرجع (اختياري): سورة المؤمنون: ١-٥',
                      isDense: true),
                ),
              ),
            if (p.image != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: kLine)),
                    child: Image.memory(base64Decode(p.image!),
                        fit: BoxFit.contain),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => p.image = null);
                      _touch();
                    },
                    child: const Text('حذف الصورة'),
                  ),
                ]),
              ),
            if (p.table != null && p.table!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(children: [
                  const Icon(Icons.table_chart_outlined,
                      size: 18, color: kMuted),
                  const SizedBox(width: 6),
                  Text('جدول ${p.table!.length}×${p.table!.first.length}',
                      style: const TextStyle(fontSize: 12, color: kMuted)),
                  TextButton(
                      onPressed: () => _tableFor(p, b, compare: false),
                      child: const Text('تعديل')),
                  TextButton(
                    onPressed: () {
                      setState(() => p.table = null);
                      _touch();
                    },
                    child: const Text('حذف'),
                  ),
                ]),
              ),
            if (isMcq && p.options.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(p.options.where((o) => o.trim().isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kMuted)),
              ),
          ]),
        ),
        IconButton(
          tooltip: 'حجم الخط والتنسيق',
          icon: const Icon(Icons.format_size, size: 21, color: kTeal),
          onPressed: () => _fn(p, b).requestFocus(),
        ),
        IconButton(
          tooltip: 'أدوات: معادلة، صورة، جدول، خيارات',
          icon: const Icon(Icons.tune, size: 20, color: kTeal),
          onPressed: () => _openFull(b, p),
        ),
        IconButton(
          tooltip: 'حذف',
          icon: const Icon(Icons.delete_outline, size: 20, color: kMuted),
          onPressed: () {
            setState(() => b.picked.removeAt(i));
            _touch();
          },
        ),
      ]),
    );
  }

  Widget _tabs() {
    final n = d.questions.length;
    final cur = _cur.clamp(0, n - 1);
    return Container(
      height: 52,
      color: kBg,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          for (var i = 0; i < n; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() {
                    _cur = i;
                    _activeQ = null;
                    _activeB = null;
                  });
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == cur ? kTeal : kTealBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('س${i + 1}',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: i == cur ? Colors.white : kTeal)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _addQuestion,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kTeal),
                ),
                child: const Icon(Icons.add, color: kTeal, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// شريط إضافة ثابت أسفل الشاشة: يعمل على السؤال المحدد.
  Widget _quickStrip() {
    final qi = _cur.clamp(0, d.questions.length - 1);
    final q = d.questions[qi];
    final b = q.branches.last;
    Widget chip(String l, String k) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
          child: ActionChip(
            label: Text(l,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: kTeal, fontSize: 13)),
            backgroundColor: kTealBg,
            side: BorderSide.none,
            onPressed: () => k == 'more'
                ? _addToQuestion(qi, b)
                : _applyAction(k, qi, b),
          ),
        );
    return Container(
      color: Colors.white,
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [
          chip('فرع', 'branch'),
          chip('معادلة', 'eq'),
          chip('جدول', 'table'),
          chip('صورة', 'image'),
          chip('أبيات', 'poem'),
          chip('آية', 'verse'),
          chip('نص / قطعة', 'passage'),
          chip('مطابقة', 'match'),
          chip('المزيد', 'more'),
        ],
      ),
    );
  }

  Widget _infoCard() {
    final parts = <String>[
      if (d.grade.trim().isNotEmpty) d.grade.trim(),
      if (d.subject.trim().isNotEmpty) d.subject.trim(),
      if (d.minutes > 0) '${d.minutes} دقيقة',
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => InfoScreen(draft: d, editing: true)));
        if (mounted) {
          _touch();
          setState(() {});
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: kTealBg, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.edit_outlined, color: kTeal, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.titleText,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              if (parts.isNotEmpty)
                Text(parts.join(' · '),
                    style: const TextStyle(fontSize: 12, color: kMuted)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _card(int qi) {
    final q = d.questions[qi];
    final single = !q.hasBranches;
    final free = q.branches.length == 1 && q.branches[0].type == QType.free;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: free ? kMuted : kTeal,
                borderRadius: BorderRadius.circular(10)),
            child: Text(free ? 'نص' : (_ltr ? 'Q${qi + 1}' : 'س${qi + 1}'),
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 8),
          if (single) _marksChip(q.branches[0]),
          const Spacer(),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: kMuted),
            onSelected: (v) => _menu(qi, v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'dup', child: Text('تكرار')),
              PopupMenuItem(value: 'up', child: Text('نقل للأعلى')),
              PopupMenuItem(value: 'down', child: Text('نقل للأسفل')),
              PopupMenuItem(value: 'del', child: Text('حذف')),
            ],
          ),
        ]),
        const SizedBox(height: 8),
        if (!q.branches.every((b) => b.type == QType.free))
        TextFormField(
          key: ValueKey('title-${identityHashCode(q)}'),
          initialValue: q.title,
          textDirection: _ltr ? TextDirection.ltr : TextDirection.rtl,
          onChanged: (v) {
            q.title = v;
            _touch();
          },
          decoration: InputDecoration(
              hintText: _ltr
                  ? 'Question title (e.g. Grammar)'
                  : 'عنوان السؤال (اختياري، مثل: قواعد)'),
        ),
        for (var bi = 0; bi < q.branches.length; bi++) _branch(qi, bi),
      ]),
    );
  }

  void _forward() {
    _syncTotal();
    _timer?.cancel();
    _dirty = false;
    if (widget.editing) {
      _st.updatePaper(d);
      Navigator.of(context).pop();
      return;
    }
    _st.savePaper(d);
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DoneScreen(draft: d, isNew: true)));
  }

  @override
  Widget build(BuildContext context) {
    StyledController.basePt = _basePt;
    final sum = _sum;
    final ok = sum > 0 && sum == d.totalMarks;
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.titleText,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(_saving ? 'جارٍ الحفظ…' : 'محفوظ على الجهاز',
              style: const TextStyle(fontSize: 12, color: kMuted)),
        ]),
        actions: [
          IconButton(
            tooltip: 'تراجع',
            icon: const Icon(Icons.undo),
            onPressed: _undo.isEmpty && _snap() == _last ? null : _doUndo,
          ),
          IconButton(
            tooltip: 'إعادة',
            icon: const Icon(Icons.redo),
            onPressed: _redo.isEmpty ? null : _doRedo,
          ),
          IconButton(
            tooltip: 'تصميم الورقة والترويسة',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DesignScreen(draft: d)));
              if (mounted) {
                _touch();
                setState(() {});
              }
            },
          ),
          IconButton(
            tooltip: 'معلومات الورقة',
            icon: const Icon(Icons.tune),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => InfoScreen(draft: d, editing: true)));
              if (mounted) {
                _touch();
                setState(() {});
              }
            },
          ),
          IconButton(
            tooltip: widget.editing ? 'تم' : 'التالي',
            icon: const Icon(Icons.arrow_forward),
            onPressed: _forward,
          ),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: kTealBg,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(children: [
            Icon(ok ? Icons.check_circle_outline : Icons.tag,
                size: 18, color: kTeal),
            const SizedBox(width: 6),
            Text(
                sum == 0
                    ? 'لم تُحدَّد الدرجات بعد'
                    : 'مجموع الدرجات: $sum من ${d.totalMarks}',
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: kTeal)),
            const Spacer(),
            Text(questionsLabel(d.count),
                style: const TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
        _tabs(),
        Expanded(
          child: ListView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              _infoCard(),
              _card(_cur.clamp(0, d.questions.length - 1)),
            ],
          ),
        ),
        if (_activeQ != null) _fmtBar(),
        if (_activeQ == null) _quickStrip(),
        BottomActions(children: [
          Row(children: [
            Expanded(
              flex: 2,
              child: _barBtn('معاينة', Icons.description_outlined, false, () {
                _syncTotal();
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => PreviewScreen(draft: d)));
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: _barBtn(widget.editing ? 'تم' : 'التالي',
                  Icons.arrow_back, true, _forward),
            ),
          ]),
        ]),
      ]),
    );
  }
}


/// حقل نص يُظهر **الغامق** و __الخط تحته__ و [[حجم:نص]] بصرياً أثناء الكتابة.
class StyledController extends TextEditingController {
  StyledController({super.text});

  /// حجم الخط الأساسي للورقة (لحساب نسبة التكبير في الحقل).
  static double basePt = 12;

  static final sizeRe =
      RegExp(r'\[\[(\d+(?:\.\d+)?):(.*?)\]\]', dotAll: true);

  List<InlineSpan> _fmt(String t, TextStyle base, TextStyle dim) {
    final out = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*|__(.+?)__', dotAll: true);
    var last = 0;
    for (final m in re.allMatches(t)) {
      if (m.start > last) out.add(TextSpan(text: t.substring(last, m.start)));
      final bold = m.group(1) != null;
      final inner = (bold ? m.group(1) : m.group(2))!;
      final mark = bold ? '**' : '__';
      out.add(TextSpan(text: mark, style: dim));
      out.add(TextSpan(
          text: inner,
          style: bold
              ? const TextStyle(fontWeight: FontWeight.w900)
              : const TextStyle(decoration: TextDecoration.underline)));
      out.add(TextSpan(text: mark, style: dim));
      last = m.end;
    }
    if (last < t.length) out.add(TextSpan(text: t.substring(last)));
    return out;
  }

  @override
  TextSpan buildTextSpan(
      {required BuildContext context,
      TextStyle? style,
      required bool withComposing}) {
    final base = style ?? const TextStyle();
    final dim = base.copyWith(
        color: const Color(0x44000000), fontWeight: FontWeight.w400);
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in sizeRe.allMatches(text)) {
      if (m.start > last) {
        spans.addAll(_fmt(text.substring(last, m.start), base, dim));
      }
      final n = double.tryParse(m.group(1)!) ?? basePt;
      final fs = ((base.fontSize ?? 16) * n / basePt).clamp(8.0, 60.0);
      final tiny = dim.copyWith(fontSize: 9);
      spans.add(TextSpan(text: '[[${m.group(1)}:', style: tiny));
      spans.add(TextSpan(
          style: TextStyle(fontSize: fs),
          children: _fmt(m.group(2)!, base, dim)));
      spans.add(TextSpan(text: ']]', style: tiny));
      last = m.end;
    }
    if (last < text.length) spans.addAll(_fmt(text.substring(last), base, dim));
    return TextSpan(style: base, children: spans);
  }
}
