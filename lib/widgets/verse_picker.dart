import 'package:flutter/material.dart';

import '../quran.dart';
import '../theme.dart';

/// نافذة اختيار آية (أو عدة آيات متتابعة) من القرآن بالبحث.
/// البحث بدون تشكيل: كلمات من الآية، أو اسم السورة، أو «سورة رقم:آية» مثل 23:1.
class VersePicker extends StatefulWidget {
  const VersePicker({super.key});

  @override
  State<VersePicker> createState() => _VersePickerState();
}

class _VersePickerState extends State<VersePicker> {
  final _q = TextEditingController();
  List<AyahHit> _hits = const [];
  final List<AyahHit> _sel = [];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  bool _isSel(AyahHit h) =>
      _sel.any((e) => e.surah == h.surah && e.ayah == h.ayah);

  void _toggle(AyahHit h) {
    setState(() {
      if (_isSel(h)) {
        _sel.removeWhere((e) => e.surah == h.surah && e.ayah == h.ayah);
      } else {
        _sel.add(h);
        _sel.sort((a, b) =>
            a.surah != b.surah ? a.surah - b.surah : a.ayah - b.ayah);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85 -
            (bottom > 0 ? 0 : 0),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close)),
              const Spacer(),
              const Text('اختيار آية من القرآن الكريم',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              controller: _q,
              autofocus: true,
              onChanged: (v) =>
                  setState(() => _hits = Quran.instance.search(v)),
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'ابحث بكلمات من الآية، أو اسم السورة، أو 23:1',
                  isDense: true),
            ),
          ),
          if (_sel.isNotEmpty)
            Container(
              width: double.infinity,
              color: kTealBg,
              padding: const EdgeInsets.all(10),
              child: Text(
                  'المحدد: ${_sel.map((e) => '${e.surahName} ${e.ayah + 1}').join('، ')}'
                  '\nاضغط آية لإضافتها أو إزالتها (يمكنك اختيار آيات متتابعة).',
                  style: const TextStyle(fontSize: 12)),
            ),
          Expanded(
            child: _hits.isEmpty
                ? const Center(
                    child: Text('اكتب للبحث في المصحف',
                        style: TextStyle(color: kMuted)))
                : ListView.separated(
                    itemCount: _hits.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final h = _hits[i];
                      return ListTile(
                        onTap: () => _toggle(h),
                        selected: _isSel(h),
                        selectedTileColor: kTealBg,
                        title: Text(h.text,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 20,
                                height: 1.8)),
                        subtitle: Text('سورة ${h.surahName} · آية ${h.ayah + 1}',
                            style: const TextStyle(fontSize: 12)),
                        trailing: _isSel(h)
                            ? const Icon(Icons.check_circle, color: kTeal)
                            : null,
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(children: [
              OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إلغاء')),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      _sel.isEmpty ? null : () => Navigator.pop(context, _sel),
                  icon: const Icon(Icons.check),
                  label: Text('إدراج (${_sel.length})'),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
