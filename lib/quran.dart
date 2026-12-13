import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// آية واحدة من المصحف.
class AyahHit {
  const AyahHit(this.surah, this.surahName, this.ayah, this.text);
  final int surah;
  final String surahName;
  final int ayah;
  final String text;
}

/// نص القرآن (رواية حفص بالرسم العثماني) مع بحث بدون تشكيل.
class Quran {
  Quran._();
  static final Quran instance = Quran._();

  List<List<dynamic>>? _data; // [id, name, [verses]]
  List<String>? _norm; // نص كل آية مبسّط للبحث
  final List<int> _surahOf = [];
  final List<int> _ayahOf = [];

  Future<void> load() async {
    if (_data != null) return;
    final raw = await rootBundle.loadString('assets/quran.json');
    final list = (jsonDecode(raw) as List).cast<List<dynamic>>();
    final norm = <String>[];
    for (var s = 0; s < list.length; s++) {
      final vs = (list[s][2] as List).cast<String>();
      for (var a = 0; a < vs.length; a++) {
        norm.add(normalize(vs[a]));
        _surahOf.add(s);
        _ayahOf.add(a);
      }
    }
    _norm = norm;
    _data = list;
  }

  /// يزيل التشكيل وعلامات المصحف ويوحّد الألف والياء والتاء المربوطة.
  static String normalize(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if ((r >= 0x064B && r <= 0x065F) ||
          r == 0x0670 ||
          (r >= 0x06D6 && r <= 0x06ED) ||
          r == 0x0640) {
        continue;
      }
      switch (r) {
        case 0x0671:
        case 0x0622:
        case 0x0623:
        case 0x0625:
          b.writeCharCode(0x0627);
          break;
        case 0x0649:
        case 0x06CC:
          b.writeCharCode(0x064A);
          break;
        case 0x0629:
          b.writeCharCode(0x0647);
          break;
        default:
          b.writeCharCode(r);
      }
    }
    return b.toString().trim();
  }

  String surahName(int i) => _data![i][1] as String;
  int get surahCount => _data?.length ?? 0;
  int ayahCount(int i) => (_data![i][2] as List).length;

  AyahHit get(int surah, int ayah) => AyahHit(
      surah, surahName(surah), ayah, (_data![surah][2] as List)[ayah] as String);

  /// بحث بالنص أو باسم السورة أو بـ «سورة:آية».
  List<AyahHit> search(String q, {int limit = 40}) {
    if (_data == null) return const [];
    final qn = normalize(q);
    if (qn.isEmpty) return const [];
    final out = <AyahHit>[];
    // رقم السورة:الآية
    final m = RegExp(r'^(\d+)\s*[:\-/]\s*(\d+)$').firstMatch(q.trim());
    if (m != null) {
      final s = int.parse(m.group(1)!) - 1;
      final a = int.parse(m.group(2)!) - 1;
      if (s >= 0 && s < _data!.length && a >= 0 && a < ayahCount(s)) {
        return [get(s, a)];
      }
    }
    // اسم السورة (مع رقم آية اختياري)
    final parts = qn.split(RegExp(r'\s+'));
    final last = int.tryParse(parts.last);
    final nameQ = last != null ? parts.sublist(0, parts.length - 1).join(' ') : qn;
    if (nameQ.isNotEmpty) {
      for (var s = 0; s < _data!.length; s++) {
        final n = normalize(surahName(s));
        if (n == nameQ || n == normalize('ال$nameQ') || n.replaceFirst('ال', '') == nameQ) {
          if (last != null && last >= 1 && last <= ayahCount(s)) {
            return [get(s, last - 1)];
          }
          for (var a = 0; a < ayahCount(s) && out.length < limit; a++) {
            out.add(get(s, a));
          }
          return out;
        }
      }
    }
    for (var i = 0; i < _norm!.length && out.length < limit; i++) {
      if (_norm![i].contains(qn)) out.add(get(_surahOf[i], _ayahOf[i]));
    }
    return out;
  }
}
