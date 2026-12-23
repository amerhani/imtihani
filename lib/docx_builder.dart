import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'models.dart';

/// يصدّر الورقة كملف Word (.docx) قابل للتعديل. بدون صور (تُترك مكانها فارغة).
class DocxBuilder {
  DocxBuilder(this.d);
  final ExamDraft d;
  final _b = StringBuffer();

  bool get en => d.isEn;

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  /// يحوّل رموز الكسور والجذور إلى نص عادي مقروء.
  static String plain(String s) {
    var t = s;
    final frac = RegExp(r'\{([^{}|]*)\|([^{}]*)\}');
    for (var i = 0; i < 6 && frac.hasMatch(t); i++) {
      t = t.replaceAllMapped(frac, (m) => '(${m[1]})/(${m[2]})');
    }
    t = t.replaceAllMapped(RegExp(r'([√∛])\{([^{}]*)\}'), (m) => '${m[1]}(${m[2]})');
    return t;
  }

  /// فقرة: [text] قد يحوي **غامق** و__خط تحته__.
  void _p(String text,
      {bool bold = false,
      int size = 26,
      String align = '',
      bool rtl = true,
      int after = 60,
      bool border = false}) {
    final runs = StringBuffer();
    final re = RegExp(r'\*\*(.+?)\*\*|__(.+?)__', dotAll: true);
    void run(String t, {bool b = false, bool u = false, int? fs}) {
      if (t.isEmpty) return;
      runs.write('<w:r><w:rPr>'
          '<w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial"/>'
          '${(bold || b) ? '<w:b/><w:bCs/>' : ''}'
          '${u ? '<w:u w:val="single"/>' : ''}'
          '${rtl ? '<w:rtl/>' : ''}'
          '<w:sz w:val="${fs ?? size}"/><w:szCs w:val="${fs ?? size}"/></w:rPr>'
          '<w:t xml:space="preserve">${_esc(t)}</w:t></w:r>');
    }

    final src = plain(text);
    final sz = RegExp(r'\[\[(\d+(?:\.\d+)?):(.*?)\]\]', dotAll: true);
    void fmt(String t, int fs) {
      var l = 0;
      for (final m in re.allMatches(t)) {
        run(t.substring(l, m.start), fs: fs);
        run(m.group(1) ?? m.group(2)!,
            b: m.group(1) != null, u: m.group(2) != null, fs: fs);
        l = m.end;
      }
      run(t.substring(l), fs: fs);
    }

    var ls = 0;
    for (final m in sz.allMatches(src)) {
      fmt(src.substring(ls, m.start), size);
      fmt(m.group(2)!, ((double.tryParse(m.group(1)!) ?? 13) * 2).round());
      ls = m.end;
    }
    fmt(src.substring(ls), size);
    _b.write('<w:p><w:pPr>'
        '${border ? '<w:pBdr><w:bottom w:val="single" w:sz="6" w:space="1" w:color="888888"/></w:pBdr>' : ''}'
        '${rtl ? '<w:bidi/>' : ''}'
        '<w:spacing w:after="$after"/>'
        '${align.isNotEmpty ? '<w:jc w:val="$align"/>' : ''}'
        '</w:pPr>$runs</w:p>');
  }

  void _table(List<List<String>> rows) {
    if (rows.isEmpty) return;
    _b.write('<w:tbl><w:tblPr><w:tblW w:w="5000" w:type="pct"/><w:bidiVisual/>'
        '<w:tblBorders>'
        '<w:top w:val="single" w:sz="4" w:color="444444"/><w:left w:val="single" w:sz="4" w:color="444444"/>'
        '<w:bottom w:val="single" w:sz="4" w:color="444444"/><w:right w:val="single" w:sz="4" w:color="444444"/>'
        '<w:insideH w:val="single" w:sz="4" w:color="444444"/><w:insideV w:val="single" w:sz="4" w:color="444444"/>'
        '</w:tblBorders></w:tblPr>');
    for (var r = 0; r < rows.length; r++) {
      _b.write('<w:tr>');
      for (final c in rows[r]) {
        final sb = _b.length;
        _b.write('<w:tc><w:tcPr><w:tcW w:w="0" w:type="auto"/></w:tcPr>');
        _p(c, bold: r == 0, align: 'center', after: 40);
        if (_b.length == sb) _p('');
        _b.write('</w:tc>');
      }
      _b.write('</w:tr>');
    }
    _b.write('</w:tbl>');
    _p('', after: 40);
  }

  static const _letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];
  static const _ordinals = [
    'الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس',
    'السادس', 'السابع', 'الثامن', 'التاسع', 'العاشر',
  ];

  String _num(int n) {
    if (d.digits == 'en' || (d.digits == '' && en)) return '$n';
    const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return '$n'.split('').map((c) => ar[int.parse(c)]).join();
  }

  bool _unnum(QType t) =>
      t == QType.free ||
      t == QType.poem ||
      t == QType.passage ||
      t == QType.verse ||
      t == QType.match;

  Uint8List build() {
    final h = d.header;
    if (h.show) {
      if (h.ministry && d.ministry.trim().isNotEmpty) {
        _p(d.ministry.trim(), bold: true, align: 'center', after: 0);
      }
      if (h.directorate && d.directorate.trim().isNotEmpty) {
        _p(d.directorate.trim(), bold: true, align: 'center', after: 0);
      }
      if (h.school && d.school.trim().isNotEmpty) {
        _p(d.school.trim(), bold: true, align: 'center', after: 80);
      }
    }
    _p('${d.titleText} - ${d.subject}', bold: true, size: 32, align: 'center');
    final info = <String>[
      if (d.grade.trim().isNotEmpty) d.grade.trim(),
      if (d.minutes > 0) (en ? '${d.minutes} min' : 'الزمن: ${_num(d.minutes)} دقيقة'),
      if (d.totalMarks > 0) (en ? 'Marks: ${d.totalMarks}' : 'الدرجة: ${_num(d.totalMarks)}'),
    ];
    if (info.isNotEmpty) {
      _p(info.join('    |    '), align: 'center', after: 40);
    }
    if (!en) {
      _p('الاسم: ....................................    الشعبة: ..........',
          after: 120, border: true);
    }
    for (var qi = 0; qi < d.questions.length; qi++) {
      final q = d.questions[qi];
      final pre = en
          ? 'Q${qi + 1}/'
          : (d.design.numStyle == 1 && qi < _ordinals.length
              ? 'السؤال ${_ordinals[qi]}:'
              : 'س${_num(qi + 1)}:');
      final title = q.title.trim();
      _p('$pre ${title.isEmpty ? '' : title}   (${_num(q.marks)} ${en ? 'marks' : 'درجة'})',
          bold: true, size: 28, after: 80);
      for (final b in q.branches) {
        final items = b.picked
            .where((x) =>
                x.text.trim().isNotEmpty ||
                x.options.any((o) => o.trim().isNotEmpty) ||
                (x.table != null && x.table!.isNotEmpty))
            .toList();
        if (items.isEmpty) continue;
        final ins = b.instruction.trim().isNotEmpty
            ? b.instruction.trim()
            : (en ? b.type.instructionEn(items.length) : b.type.instruction(items.length));
        if (ins.trim().isNotEmpty && !_unnum(b.type)) {
          _p('$ins${q.branches.length > 1 ? '  (${_num(b.marks)})' : ''}',
              bold: true, after: 60);
        }
        if (b.words.trim().isNotEmpty) {
          _p('(${b.words.trim().split(RegExp(r'[,،]')).map((e) => e.trim()).join(' - ')})',
              align: 'center');
        }
        var n = 0;
        for (final it in items) {
          final num = _unnum(b.type) ? '' : '${_num(++n)}- ';
          switch (b.type) {
            case QType.poem:
              final l = it.text.split('\n');
              _table([
                [l.isNotEmpty ? l[0] : '', l.length > 1 ? l[1] : '']
              ]);
              break;
            case QType.match:
              final l = it.text.split('\n').where((e) => e.trim().isNotEmpty).toList();
              final half = (l.length / 2).ceil();
              _table([
                [en ? 'A' : 'أ', en ? 'B' : 'ب'],
                for (var i = 0; i < half; i++)
                  [l[i], i + half < l.length ? l[i + half] : ''],
              ]);
              break;
            case QType.verse:
              _p('﴿ ${it.text.trim()} ﴾', size: 30, align: 'center');
              if (it.answer.trim().isNotEmpty) {
                _p('(${it.answer.trim()})', size: 22, align: 'center');
              }
              break;
            case QType.passage:
              _p(it.text.trim(), after: 100);
              break;
            case QType.trueFalse:
              _p('$num${it.text.trim()}   (        )');
              break;
            default:
              _p('$num${it.text.trim()}');
          }
          if (b.type == QType.mcq) {
            for (var o = 0; o < it.options.length; o++) {
              _p('${_letters[o % 6]}) ${it.options[o]}', after: 20);
            }
          }
          if (it.table != null &&
              it.table!.isNotEmpty &&
              b.type != QType.poem &&
              b.type != QType.match) {
            _table(it.table!);
          }
          final lines = b.lines ?? (d.answerOnPaper ? b.lineCount : 0);
          for (var i = 0; i < lines; i++) {
            _p('.' * 110, after: 40, rtl: false);
          }
        }
      }
    }
    if (d.design.closingShow) {
      _p(
          d.design.closing.trim().isNotEmpty
              ? d.design.closing.trim()
              : (en
                  ? '~ Do your best, and success will follow ~'
                  : 'انتهت الأسئلة · مع تمنياتنا لكم بالنجاح والتوفيق'),
          bold: true,
          align: 'center');
    }

    const ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
    final doc = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document $ns><w:body>$_b'
        '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="850" w:right="850" w:bottom="850" w:left="850" w:header="400" w:footer="400" w:gutter="0"/>'
        '<w:bidi/></w:sectPr></w:body></w:document>';
    const ct = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '</Types>';
    const rels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '</Relationships>';
    final ar = Archive();
    void add(String n, String c) {
      final b = utf8.encode(c);
      ar.addFile(ArchiveFile(n, b.length, b));
    }

    add('[Content_Types].xml', ct);
    add('_rels/.rels', rels);
    add('word/document.xml', doc);
    return Uint8List.fromList(ZipEncoder().encode(ar)!);
  }
}
