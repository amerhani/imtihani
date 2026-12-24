import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../pdf_builder.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'info_screen.dart';
import '../widgets/header_editor.dart';
import '../widgets/pt_picker.dart';

const _textColors = <(String, String)>[
  ('أسود', '#000000'),
  ('رمادي داكن', '#333333'),
  ('أزرق داكن', '#16324F'),
  ('أخضر داكن', '#1B4D3E'),
  ('بني', '#5A3A1F'),
];

const _accents = <(String, String)>[
  ('بلا', ''),
  ('رمادي', '#E4E4E4'),
  ('أزرق فاتح', '#EAF0FA'),
  ('أخضر فاتح', '#DDF1E8'),
  ('أصفر', '#FFF3C4'),
  ('وردي', '#FBE3EA'),
];

const _tabs = ['القوالب', 'الخطوط والألوان', 'الترويسة', 'معلومات الورقة', 'التذييل'];

/// تصميم الورقة: قوالب جاهزة وألوان وإطار وترقيم وذيل، مع معاينة حية.
class DesignScreen extends StatefulWidget {
  const DesignScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  State<DesignScreen> createState() => _DesignScreenState();
}

class _DesignScreenState extends State<DesignScreen> {
  ExamDraft get d => widget.draft;
  PaperDesign get ds => d.design;
  int _tab = 0;
  int _rev = 0;
  bool _showPreview = true;
  late final TextEditingController _closing;
  late final TextEditingController _footer;

  @override
  void initState() {
    super.initState();
    _closing = TextEditingController(text: ds.closing);
    _footer = TextEditingController(text: ds.footer);
  }

  @override
  void dispose() {
    _closing.dispose();
    _footer.dispose();
    super.dispose();
  }

  void _chg([VoidCallback? f]) {
    setState(() {
      f?.call();
      _rev++;
    });
    final st = context.read<AppState>();
    if (st.papers.any((e) => e.id == d.id)) st.updatePaper(d);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(t,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      );

  Widget _stepper(String text, VoidCallback minus, VoidCallback plus) => Row(
        children: [
          IconButton(
              onPressed: minus, icon: const Icon(Icons.remove_circle_outline)),
          Text(text,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          IconButton(
              onPressed: plus, icon: const Icon(Icons.add_circle_outline)),
        ],
      );

  Widget _body() {
    switch (_tab) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('تصاميم جاهزة'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in PaperDesign.presetNames.entries)
              Pill(
                label: e.value,
                selected: ds.preset == e.key,
                onTap: () => _chg(() {
                  ds.applyPreset(e.key);
                }),
              ),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text('اختر قالباً ثم عدّل عليه من بقية التبويبات.',
                style: TextStyle(fontSize: 13, color: kMuted)),
          ),
        ]);
      case 1:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('حجم الخط (بالنقطة، مثل Word)'),
          Builder(builder: (ctx) {
            final base = ctx.read<AppState>().paperFontPt;
            final abs = base + ds.fontAdj;
            void setAbs(double v) =>
                _chg(() => ds.fontAdj = v.clamp(8, 20).toDouble() - base);
            String fmt(double v) =>
                v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _stepper(fmt(abs), () => setAbs(abs.ceilToDouble() - 1),
                  () => setAbs(abs.floorToDouble() + 1)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final n in [8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20])
                  ChoiceChip(
                    label: Text('$n',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                    selected: (abs - n).abs() < 0.26,
                    onSelected: (_) => setAbs(n.toDouble()),
                  ),
              ]),
            ]);
          }),
          SwitchRow(
              title: 'خط عريض لكل النص',
              subtitle: 'يطبع الورقة كلها بخط غامق.',
              value: ds.boldAll,
              onChanged: (v) => _chg(() => ds.boldAll = v)),
          _label('أصغر حجم خط عند التصغير التلقائي (صفحة واحدة)'),
          _stepper('${ds.minFont.toStringAsFixed(1)}',
              () => _chg(() => ds.minFont = (ds.minFont - 0.5).clamp(5, 14)),
              () => _chg(() => ds.minFont = (ds.minFont + 0.5).clamp(5, 14))),
          const Padding(
            padding: EdgeInsets.only(top: 4, bottom: 4),
            child: Text(
                'كلما قلّ الرقم يسمح بتصغير أكبر. ارفعه إذا صار الخط صغيراً جداً، وستمتد الورقة لصفحة ثانية بدل التصغير. أو أطفئ "صفحة واحدة" من شاشة الورقة جاهزة.',
                style: TextStyle(fontSize: 13, color: kMuted)),
          ),
          _label('لون النصوص'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in _textColors)
              Pill(
                  label: c.$1,
                  selected: ds.textColor == c.$2,
                  onTap: () => _chg(() => ds.textColor = c.$2)),
          ]),
          _label('تظليل عناوين الأسئلة'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in _accents)
              Pill(
                  label: c.$1,
                  selected: ds.accent == c.$2,
                  onTap: () => _chg(() => ds.accent = c.$2)),
          ]),
          _label('ترقيم الأسئلة'),
          SegmentBar(
            labels: const ['س١:', 'السؤال الأول:', 'Q1/'],
            index: ds.numStyle,
            onChanged: (i) => _chg(() => ds.numStyle = i),
          ),
          const SizedBox(height: 8),
          SwitchRow(
              title: 'إطار حول الصفحة',
              value: ds.border,
              onChanged: (v) => _chg(() => ds.border = v)),
          SwitchRow(
              title: 'خط فاصل بين الأسئلة',
              value: ds.separator,
              onChanged: (v) => _chg(() => ds.separator = v)),
        ]);
      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          SwitchRow(
              title: 'بسم الله الرحمن الرحيم',
              value: ds.bismillah,
              onChanged: (v) => _chg(() => ds.bismillah = v)),
          const SizedBox(height: 8),
          HeaderEditor(draft: d, onChanged: () => _chg()),
        ]);
      case 3:
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: InfoScreen(
              draft: d, editing: true, embedded: true, onChanged: () => _chg()),
        );
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          SwitchRow(
              title: 'عبارة الختام',
              value: ds.closingShow,
              onChanged: (v) => _chg(() => ds.closingShow = v)),
          if (ds.closingShow)
            LabeledField(
              label: 'نص العبارة (فارغ = الافتراضي)',
              controller: _closing,
              hint: 'مع تمنياتنا لكم بالنجاح والتوفيق',
              onChanged: (v) => _chg(() => ds.closing = v),
            ),
          _label('نزول عبارة الختام والتوقيع'),
          _stepper('${ds.closingGap}',
              () => _chg(() => ds.closingGap = (ds.closingGap - 2).clamp(0, 60)),
              () => _chg(() => ds.closingGap = (ds.closingGap + 2).clamp(0, 60))),
          const SizedBox(height: 8),
          SwitchRow(
              title: 'ترقيم الصفحات',
              value: ds.pageNum,
              onChanged: (v) => _chg(() => ds.pageNum = v)),
          _label('حجم خط التذييل (بالنقطة)'),
          PtPicker(
            value: ds.footerSize,
            min: 6,
            max: 16,
            presets: const [7, 8, 9, 10, 11, 12, 14],
            onChanged: (v) => _chg(() => ds.footerSize = v),
          ),
          const SizedBox(height: 8),
          LabeledField(
            label: 'نص أسفل الصفحات (مثل: يتبع)',
            controller: _footer,
            onChanged: (v) => _chg(() => ds.footer = v),
          ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('تصميم الورقة')),
      body: Column(children: [
        if (_showPreview)
          SizedBox(
            height: 280,
            child: PdfPreview(
              key: ValueKey(_rev),
              build: (_) => PdfBuilder(d,
                      fontPt: st.paperFontPt, logoB64: st.logoB64)
                  .build(),
              useActions: false,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              maxPageWidth: 360,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Pill(
                          label: _tabs[i],
                          selected: _tab == i,
                          onTap: () => setState(() => _tab = i)),
                    ),
                ]),
              ),
            ),
            IconButton(
              tooltip: _showPreview ? 'إخفاء المعاينة' : 'إظهار المعاينة',
              icon: Icon(
                  _showPreview ? Icons.visibility_off : Icons.visibility,
                  color: kTeal),
              onPressed: () => setState(() => _showPreview = !_showPreview),
            ),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [_body()],
          ),
        ),
      ]),
    );
  }
}
