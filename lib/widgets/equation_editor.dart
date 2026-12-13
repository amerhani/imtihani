import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'math_pad.dart';
import 'math_text.dart';

const _basicKeys = [
  '7', '8', '9', '4', '5', '6', '1', '2', '3', '0', 'x', 'y', 'z', 'a', 'b',
  'c', 'n', 'm', '+', '−', '×', '÷', '=', '(', ')', '.', ',', '|',
];

const _cmpKeys = [
  '<', '>', '≤', '≥', '≠', '≈', '±', '∈', '∉', '⊂', '∪', '∩', '∅', 'ℕ', 'ℤ',
  'ℚ', 'ℝ', '{', '}', '∴', '∵', '⇒', '⇔',
];

const _geoKeys = [
  'π', '∠', '⊥', '∥', '△', '°', 'θ', 'α', 'β', 'γ', 'λ', 'μ', 'Ω', 'Δ', 'Σ',
  '∫', '∞', 'sin', 'cos', 'tan', 'log', 'lim', '′', '″', '≅', '∼',
];

const _chemKeys = [
  '→', '⇌', '↑', '↓', '+', '(', ')', '⁺', '⁻', '²⁺', '³⁺', '²⁻', 'Δ', '·',
  'H', 'O', 'C', 'N', 'Na', 'Cl', 'Ca', 'Mg', 'Fe', 'S', 'K', 'Al', 'Cu', 'Zn',
  '(aq)', '(s)', '(l)', '(g)',
];

/// محرر المعادلات: معاينة حيّة + أزرار كسر/أس/جذر/رموز. يرجع نص المعادلة.
Future<String?> showEquationEditor(BuildContext context,
    {String initial = '', bool chem = false}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _EqSheet(initial: initial, chem: chem),
  );
}

class _EqSheet extends StatefulWidget {
  const _EqSheet({required this.initial, required this.chem});
  final String initial;
  final bool chem;

  @override
  State<_EqSheet> createState() => _EqSheetState();
}

class _EqSheetState extends State<_EqSheet> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);
  final _mode = ScriptMode();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _c.dispose();
    _mode.dispose();
    super.dispose();
  }

  void _ins(String s, {int? cursor}) {
    final sel = _c.selection;
    final t = _c.text;
    final a = sel.isValid ? sel.start : t.length;
    final b = sel.isValid ? sel.end : t.length;
    _c.value = TextEditingValue(
      text: t.replaceRange(a, b, s),
      selection: TextSelection.collapsed(offset: a + (cursor ?? s.length)),
    );
  }

  /// يحوّل ما كُتب (أو المحدّد) إلى دليل/أس دفعة واحدة.
  void _convertSel(bool sup) {
    final sel = _c.selection;
    if (!sel.isValid || sel.isCollapsed) {
      _mode.value = _mode.value == (sup ? 1 : 2) ? 0 : (sup ? 1 : 2);
      setState(() {});
      return;
    }
    final part = _c.text.substring(sel.start, sel.end);
    final f = ScriptFormatter(ScriptMode()..value = sup ? 1 : 2);
    final r = f.formatEditUpdate(const TextEditingValue(),
        TextEditingValue(text: part));
    _ins(r.text);
  }

  Widget _key(String s, {VoidCallback? on, bool wide = false}) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: on ?? () => _ins(s),
        child: Container(
          constraints: BoxConstraints(minWidth: wide ? 64 : 42),
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: kTealBg, borderRadius: BorderRadius.circular(8)),
          child: Text(s,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final chem = widget.chem;
    final tabs = chem
        ? const ['كيمياء']
        : const ['أساسي', 'مقارنة ومجموعات', 'هندسة ومثلثات'];
    final keys = chem
        ? _chemKeys
        : (_tab == 0 ? _basicKeys : (_tab == 1 ? _cmpKeys : _geoKeys));
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.88 - bottom.clamp(0, 400),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close)),
              const Spacer(),
              Text(chem ? 'محرر المعادلات الكيميائية' : 'محرر المعادلات',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 70),
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kLine)),
            alignment: Alignment.center,
            child: _c.text.trim().isEmpty
                ? const Text('المعاينة تظهر هنا',
                    style: TextStyle(color: kMuted))
                : MathText(_c.text, size: 22),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: _c,
                inputFormatters: [ScriptFormatter(_mode)],
                minLines: 1,
                maxLines: 3,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(
                    hintText: 'اكتب المعادلة أو استعمل الأزرار', isDense: true),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ValueListenableBuilder<int>(
              valueListenable: _mode,
              builder: (_, m, __) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _chip('أس', m == 1, () => _convertSel(true)),
                  _chip('دليل (تحتية)', m == 2, () => _convertSel(false)),
                  if (!chem) ...[
                    _chip('كسر', false, () => _ins('{|}', cursor: 1)),
                    _chip('جذر √', false, () => _ins('√{}', cursor: 2)),
                    _chip('جذر تكعيبي ∛', false, () => _ins('∛{}', cursor: 2)),
                  ],
                  _chip('مسح', false, () => _c.clear()),
                  _chip('⌫', false, () {
                    final t = _c.text;
                    if (t.isEmpty) return;
                    final sel = _c.selection;
                    final p = sel.isValid && sel.start > 0 ? sel.start : t.length;
                    _c.value = TextEditingValue(
                        text: t.replaceRange(p - 1, p, ''),
                        selection: TextSelection.collapsed(offset: p - 1));
                  }),
                ],
              ),
            ),
          ),
          if (!chem)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: Text(
                  'الكسر: {البسط|المقام} · الجذر: √{ما تحته}. فعّل «أس» ثم اكتب الرقم فيصير مرفوعاً.',
                  style: const TextStyle(fontSize: 12, color: kMuted)),
            ),
          if (tabs.length > 1)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    _chip(tabs[i], _tab == i, () => setState(() => _tab = i)),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final k in keys) _key(k)]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(children: [
              OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إلغاء')),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _c.text.trim().isEmpty
                      ? null
                      : () => Navigator.pop(context, _c.text.trim()),
                  icon: const Icon(Icons.check),
                  label: const Text('حفظ'),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String l, bool on, VoidCallback f) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: ChoiceChip(
            label: Text(l), selected: on, onSelected: (_) => f()),
      );
}
