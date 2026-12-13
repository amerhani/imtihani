import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// قوالب: (النص على الزر، ما يُدرج، موضع المؤشر بعد الإدراج).
const kMathTemplates = <(String, String, int)>[
  ('كسر', '{|}', 1),
  ('√', '√{}', 2),
  ('∛', '∛{}', 2),
];

const kMathSymbols = [
  '+', '−', '×', '÷', '=', '≠', '≈', '<', '>', '≤', '≥', '±',
  '²', '³', 'ⁿ', '½', '⅓', '¼', '¾', '%', '°', 'π', '∞',
  '(', ')', '[', ']', '{', '}', '|', '∑', '∫', '∆', 'θ', 'α', 'β',
  '∠', '⊥', '∥', '△', '∈', '∉', '⊂', '∪', '∩', '∅', 'ℕ', 'ℤ', 'ℚ',
  'ℝ', '→', '⇒', '⇔', '∴', '∵', '·', '′', '″',
];

const _supMap = {
  '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶',
  '7': '⁷', '8': '⁸', '9': '⁹', '٠': '⁰', '١': '¹', '٢': '²', '٣': '³',
  '٤': '⁴', '٥': '⁵', '٦': '⁶', '٧': '⁷', '٨': '⁸', '٩': '⁹',
  '+': '⁺', '-': '⁻', '−': '⁻', '=': '⁼', '(': '⁽', ')': '⁾',
  'a': 'ᵃ', 'b': 'ᵇ', 'c': 'ᶜ', 'd': 'ᵈ', 'e': 'ᵉ', 'f': 'ᶠ', 'g': 'ᵍ',
  'h': 'ʰ', 'i': 'ⁱ', 'j': 'ʲ', 'k': 'ᵏ', 'l': 'ˡ', 'm': 'ᵐ', 'n': 'ⁿ',
  'o': 'ᵒ', 'p': 'ᵖ', 'r': 'ʳ', 's': 'ˢ', 't': 'ᵗ', 'u': 'ᵘ', 'v': 'ᵛ',
  'w': 'ʷ', 'x': 'ˣ', 'y': 'ʸ', 'z': 'ᶻ',
  'A': 'ᴬ', 'B': 'ᴮ', 'D': 'ᴰ', 'E': 'ᴱ', 'G': 'ᴳ', 'H': 'ᴴ', 'I': 'ᴵ',
  'J': 'ᴶ', 'K': 'ᴷ', 'L': 'ᴸ', 'M': 'ᴹ', 'N': 'ᴺ', 'O': 'ᴼ', 'P': 'ᴾ',
  'R': 'ᴿ', 'T': 'ᵀ', 'U': 'ᵁ', 'V': 'ⱽ', 'W': 'ᵂ',
};

const _subMap = {
  '0': '₀', '1': '₁', '2': '₂', '3': '₃', '4': '₄', '5': '₅', '6': '₆',
  '7': '₇', '8': '₈', '9': '₉', '٠': '₀', '١': '₁', '٢': '₂', '٣': '₃',
  '٤': '₄', '٥': '₅', '٦': '₆', '٧': '₇', '٨': '₈', '٩': '₉',
  '+': '₊', '-': '₋', '−': '₋', '=': '₌', '(': '₍', ')': '₎',
  'a': 'ₐ', 'e': 'ₑ', 'h': 'ₕ', 'i': 'ᵢ', 'j': 'ⱼ', 'k': 'ₖ', 'l': 'ₗ',
  'm': 'ₘ', 'n': 'ₙ', 'o': 'ₒ', 'p': 'ₚ', 'r': 'ᵣ', 's': 'ₛ', 't': 'ₜ',
  'u': 'ᵤ', 'v': 'ᵥ', 'x': 'ₓ',
};

/// وضع الكتابة: 0 عادي، 1 أس (فوق)، 2 دليل (تحت).
class ScriptMode extends ValueNotifier<int> {
  ScriptMode() : super(0);
}

/// يحوّل ما يكتبه المدرس إلى أس أو دليل مباشرة بدون علامات،
/// فعند تفعيل "أس" يصير الحرف أو الرقم المكتوب مرفوعاً فوق السطر.
class ScriptFormatter extends TextInputFormatter {
  ScriptFormatter(this.mode);

  final ScriptMode mode;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final m = mode.value;
    if (m == 0) return newValue;
    final o = oldValue.text;
    final n = newValue.text;
    final added = n.length - o.length;
    if (added <= 0) return newValue;
    var p = 0;
    while (p < o.length && p < n.length && o[p] == n[p]) {
      p++;
    }
    final ins = n.substring(p, p + added);
    final map = m == 1 ? _supMap : _subMap;
    final conv = ins.split('').map((ch) => map[ch] ?? ch).join();
    return TextEditingValue(
      text: n.replaceRange(p, p + added, conv),
      selection: TextSelection.collapsed(offset: p + conv.length),
    );
  }
}

/// شريط الرموز الرياضية، وفوقه (اختيارياً) أدوات السؤال: صورة وجدول ومقارنة.
class MathPad extends StatelessWidget {
  const MathPad({
    super.key,
    required this.target,
    required this.mode,
    this.onImage,
    this.onTable,
    this.onCompare,
    this.imageSet = false,
  });

  /// الحقل الذي تُدرج فيه الرموز.
  final TextEditingController? Function() target;
  final ScriptMode mode;
  final VoidCallback? onImage;
  final VoidCallback? onTable;
  final VoidCallback? onCompare;
  final bool imageSet;

  void _insert(String s, {int? cursor}) {
    final c = target();
    if (c == null) return;
    final sel = c.selection;
    final t = c.text;
    final start = sel.isValid ? sel.start : t.length;
    final end = sel.isValid ? sel.end : t.length;
    c.value = TextEditingValue(
      text: t.replaceRange(start, end, s),
      selection: TextSelection.collapsed(offset: start + (cursor ?? s.length)),
    );
  }

  Widget _tool(String label, IconData icon, bool on, VoidCallback f) =>
      Expanded(
        child: InkWell(
          onTap: f,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 22, color: on ? kTeal : kMuted),
              const SizedBox(height: 2),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: on ? kTeal : kMuted)),
            ]),
          ),
        ),
      );

  Widget _toggle(String label, int m, int cur) {
    final on = cur == m;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => mode.value = on ? 0 : m,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? kTeal : kTealBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: on ? Colors.white : kTeal)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: Material(
        color: Colors.white,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (onImage != null || onTable != null || onCompare != null)
            Container(
              decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: kLine))),
              child: Row(children: [
                if (onImage != null)
                  _tool(imageSet ? 'تغيير الصورة' : 'صورة',
                      Icons.image_outlined, imageSet, onImage!),
                if (onTable != null)
                  _tool('جدول', Icons.table_chart_outlined, false, onTable!),
                if (onCompare != null)
                  _tool('مقارنة', Icons.compare_arrows, false, onCompare!),
              ]),
            ),
          Container(
            height: 46,
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: kLine))),
            child: ValueListenableBuilder<int>(
              valueListenable: mode,
              builder: (_, cur, __) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: [
                  _toggle('أس', 1, cur),
                  _toggle('دليل', 2, cur),
                  for (final t in kMathTemplates)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _insert(t.$2, cursor: t.$3),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        child: Text(t.$1,
                            style: const TextStyle(
                                fontSize: 16,
                                color: kTeal,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  for (final s in kMathSymbols)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _insert(s),
                      child: Container(
                        width: 40,
                        alignment: Alignment.center,
                        child: Text(s,
                            style: const TextStyle(
                                fontSize: 20,
                                color: kTeal,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
