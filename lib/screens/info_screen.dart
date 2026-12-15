import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'design_screen.dart';
import 'editor_screen.dart';

const _grades = [
  'الأول متوسط',
  'الثاني متوسط',
  'الثالث متوسط',
  'الرابع إعدادي',
  'الخامس إعدادي',
  'السادس إعدادي',
];

/// الخطوة 3: معلومات الورقة. لكل حقل عين لإظهاره أو إخفائه في الورقة.
class InfoScreen extends StatefulWidget {
  const InfoScreen(
      {super.key,
      required this.draft,
      this.editing = false,
      this.embedded = false,
      this.onChanged});

  final ExamDraft draft;

  /// true عند فتحها من المحرر لتعديل المعلومات: الزر يحفظ ويرجع.
  final bool editing;

  /// true داخل شاشة التصميم: النموذج فقط، ويُطبَّق كل تعديل فوراً.
  final bool embedded;
  final VoidCallback? onChanged;

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  ExamDraft get d => widget.draft;
  HeaderOptions get h => d.header;

  late final TextEditingController _school;
  late final TextEditingController _title;
  late final TextEditingController _grade;
  late final TextEditingController _subject;
  late final TextEditingController _course;
  late final TextEditingController _year;
  late final TextEditingController _minutes;
  late final TextEditingController _total;
  late final TextEditingController _teacher;
  late final TextEditingController _principal;
  late final TextEditingController _ministry;
  late final TextEditingController _directorate;
  late final TextEditingController _teacherTitle;
  late final TextEditingController _note;
  late final TextEditingController _closing;
  bool _print = false;

  @override
  void initState() {
    super.initState();
    _school = TextEditingController(text: d.school);
    _title = TextEditingController(text: d.titleText);
    _grade = TextEditingController(text: d.grade);
    _subject = TextEditingController(text: d.subject);
    _course = TextEditingController(text: d.course);
    _year = TextEditingController(text: d.year);
    _minutes = TextEditingController(text: '${d.minutes}');
    _total = TextEditingController(text: '${d.totalMarks}');
    _teacher = TextEditingController(text: d.teacherName);
    _principal = TextEditingController(text: d.principalName);
    _ministry = TextEditingController(text: d.ministry);
    _directorate = TextEditingController(text: d.directorate);
    _teacherTitle = TextEditingController(text: d.teacherTitle);
    _note = TextEditingController(text: h.note);
    _closing = TextEditingController(
        text: d.design.closing.trim().isNotEmpty
            ? d.design.closing
            : _defClosing);
    if (widget.embedded) {
      for (final c in [
        _school, _title, _grade, _subject, _course, _year, _minutes, _total,
        _teacher, _principal, _ministry, _directorate, _teacherTitle, _note,
        _closing,
      ]) {
        c.addListener(_live);
      }
    }
  }

  void _live() {
    _apply();
    widget.onChanged?.call();
  }

  @override
  void dispose() {
    for (final c in [
      _school, _title, _grade, _subject, _course, _year, _minutes, _total,
      _teacher, _principal, _ministry, _directorate, _teacherTitle, _note,
      _closing,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _apply() {
    d
      ..school = _school.text.trim()
      ..customTitle = _title.text.trim()
      ..grade = _grade.text.trim()
      ..subject = _subject.text.trim()
      ..course = _course.text.trim()
      ..year = _year.text.trim()
      ..minutes = int.tryParse(_minutes.text.trim()) ?? d.minutes
      ..totalMarks = int.tryParse(_total.text.trim()) ?? d.totalMarks
      ..teacherName = _teacher.text.trim()
      ..principalName = _principal.text.trim()
      ..ministry = _ministry.text.trim()
      ..directorate = _directorate.text.trim()
      ..teacherTitle = _teacherTitle.text.trim();
    h.note = _note.text.trim();
    final c = _closing.text.trim();
    d.design.closing = c == _defClosing ? '' : c;
  }

  String get _defClosing => d.isEn
      ? '~ Do your best, and success will follow ~'
      : 'انتهت الأسئلة · مع تمنياتنا لكم بالنجاح والتوفيق';

  void _next() {
    if (_subject.text.trim().isEmpty) {
      snack(context, 'اكتب اسم المادة.');
      return;
    }
    final total = int.tryParse(_total.text.trim());
    if (total == null || total < 1) {
      snack(context, 'اكتب الدرجة الكلية كرقم أكبر من صفر.');
      return;
    }
    _apply();
    if (d.autoMarks) d.redistribute();
    if (widget.editing) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditorScreen(draft: d)),
    );
  }

  Future<void> _pickLogo() async {
    final state = context.read<AppState>();
    final src = await askImageSource(context);
    if (src == null || !mounted) return;
    try {
      final x = await ImagePicker().pickImage(
          source: src, maxWidth: 400, maxHeight: 400, imageQuality: 85);
      if (x == null || !mounted) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 1500000) {
        snack(context, 'الصورة كبيرة جداً. اختر صورة أصغر من 1.5 ميغابايت.');
        return;
      }
      await state.setLogo(base64Encode(bytes));
      setState(() => h.logo = true);
    } catch (e) {
      if (mounted) snack(context, 'تعذّر فتح الصورة: $e');
    }
  }

  Widget _eye(String label, TextEditingController c, bool shown,
      ValueChanged<bool> on,
      {String? hint,
      TextInputType? type,
      List<String>? options,
      String? help}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 4),
        TextField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: IconButton(
              tooltip: 'إظهار/إخفاء في الورقة',
              icon: Icon(shown ? Icons.visibility : Icons.visibility_off,
                  color: shown ? kTeal : kMuted),
              onPressed: () => setState(() => on(!shown)),
            ),
            suffixIcon: options == null
                ? null
                : PopupMenuButton<String>(
                    icon: const Icon(Icons.arrow_drop_down),
                    onSelected: (v) => setState(() => c.text = v),
                    itemBuilder: (_) => [
                      for (final o in options)
                        PopupMenuItem(value: o, child: Text(o)),
                    ],
                  ),
          ),
        ),
        if (help != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(help,
                style: const TextStyle(fontSize: 12, color: kMuted)),
          ),
      ]),
    );
  }

  Widget _card(List<Widget> children) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kLine),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _logoCard() {
    final logo = context.watch<AppState>().logoB64;
    return _card([
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('شعار المدرسة',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const Text('اختياري، يظهر أعلى الورقة',
                style: TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
        if (logo != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Image.memory(base64Decode(logo),
                width: 44, height: 44, fit: BoxFit.contain),
          ),
        if (logo != null)
          Switch(value: h.logo, onChanged: (v) => setState(() => h.logo = v)),
        FilledButton.tonalIcon(
          onPressed: _pickLogo,
          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
          label: Text(logo == null ? 'إضافة' : 'تغيير'),
        ),
      ]),
    ]);
  }

  List<Widget> _formItems() => [

                if (!widget.editing)
                  const Row(children: [
                    Expanded(child: StepBar(step: 3)),
                    SizedBox(width: 12),
                    Text('الخطوة 3 من 3',
                        style: TextStyle(fontSize: 13, color: kMuted)),
                  ]),
                const SizedBox(height: 16),
                _eye('اسم المدرسة', _school, h.school, (v) => h.school = v,
                    hint: 'مثلاً: متوسطة الباسقات للبنين (اختياري)'),
                _eye('عنوان الامتحان', _title, h.title, (v) => h.title = v),
                _eye('المرحلة والصف', _grade, h.grade, (v) => h.grade = v,
                    options: _grades),
                _eye('المادة', _subject, h.subject, (v) => h.subject = v),
                _eye('الكورس / الدور', _course, h.course, (v) => h.course = v,
                    hint: 'الكورس الأول'),
                _eye('السنة الدراسية', _year, h.year, (v) => h.year = v),
                _eye('المدة (بالدقائق)', _minutes, h.time, (v) => h.time = v,
                    type: TextInputType.number),
                _eye('الدرجة الكلية', _total, h.marks, (v) => h.marks = v,
                    type: TextInputType.number),
                _eye('اسم المعلّم', _teacher, h.teacher, (v) => h.teacher = v,
                    hint: 'يظهر أسفل الورقة (اختياري)'),
                _eye('اسم مدير المدرسة', _principal, h.principal,
                    (v) => h.principal = v,
                    hint: 'يظهر أسفل الورقة (اختياري)'),
                _eye('عبارة الختام', _closing, d.design.closingShow,
                    (v) => d.design.closingShow = v,
                    hint: 'تظهر أسفل الأسئلة'),
                _eye('الوزارة', _ministry, h.ministry, (v) => h.ministry = v),
                _eye('المديرية', _directorate, h.directorate,
                    (v) => h.directorate = v,
                    hint: 'المديرية العامة لتربية البصرة'),
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text('صفة المعلّم في الورقة',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final t in const [
                    'مدرس المادة',
                    'مدرسة المادة',
                    'معلم',
                    'معلمة'
                  ])
                    Pill(
                      label: t,
                      selected: _teacherTitle.text.trim() == t,
                      onTap: () => setState(() => _teacherTitle.text = t),
                    ),
                ]),
                const SizedBox(height: 8),
                LabeledField(
                  label: 'أو مسمّى مخصص',
                  controller: _teacherTitle,
                  onChanged: (_) => setState(() {}),
                ),
                SwitchRow(
                  title: 'سطر اسم الطالب والشعبة',
                  value: h.studentName,
                  onChanged: (v) => setState(() {
                    h.studentName = v;
                    h.section = v;
                  }),
                ),
                SwitchRow(
                  title: 'التاريخ في الورقة',
                  value: h.date,
                  onChanged: (v) => setState(() => h.date = v),
                ),
                const SizedBox(height: 8),
                _logoCard(),
                _card([
                  Row(children: [
                    const Expanded(
                      child: Text('الأسئلة الاختيارية',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                    ),
                    IconButton(
                      tooltip: 'إظهار/إخفاء في الورقة',
                      icon: Icon(
                          h.instruction
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: h.instruction ? kTeal : kMuted),
                      onPressed: () =>
                          setState(() => h.instruction = !h.instruction),
                    ),
                  ]),
                  Row(children: [
                    const Expanded(
                      child: Text('أجب عن عدد محدد من الأسئلة',
                          style: TextStyle(fontSize: 14, color: kMuted)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: d.answerCount > 0
                          ? () => setState(() => d.answerCount--)
                          : null,
                    ),
                    Text(d.answerCount == 0 ? 'الكل' : '${d.answerCount}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => setState(() => d.answerCount++),
                    ),
                  ]),
                  LabeledField(
                    label: 'ملاحظة أعلى الأسئلة',
                    controller: _note,
                    hint: 'مثلاً: الإجابة على الورقة نفسها',
                  ),
                ]),
                _card([
                  const Text('لغة الورقة والأرقام',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    Pill(
                        label: 'العربية',
                        selected: !d.isEn,
                        onTap: () => setState(() => d.lang = 'ar')),
                    Pill(
                        label: 'English',
                        selected: d.isEn,
                        onTap: () => setState(() => d.lang = 'en')),
                  ]),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                        'اللغة تغيّر عناوين الورقة واتجاهها وترقيمها، وتبقى النصوص المخصصة محفوظة.',
                        style:
                            TextStyle(fontSize: 12, color: kMuted, height: 1.6)),
                  ),
                  const SizedBox(height: 12),
                  const Text('أرقام الأسئلة والدرجات والصفحات',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  SegmentBar(
                    labels: const ['حسب اللغة', 'عربية ٣٢١', 'إنكليزية 321'],
                    index: d.digits == 'ar' ? 1 : d.digits == 'en' ? 2 : 0,
                    onChanged: (v) => setState(
                        () => d.digits = v == 1 ? 'ar' : v == 2 ? 'en' : ''),
                  ),
                ]),
                if (!widget.embedded)
                BigButton(
                  label: 'تصميم الورقة والخطوط والتذييل',
                  icon: Icons.palette_outlined,
                  outlined: true,
                  onPressed: () {
                    _apply();
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => DesignScreen(draft: d)));
                  },
                ),
                const SizedBox(height: 12),
                _card([
                  InkWell(
                    onTap: () => setState(() => _print = !_print),
                    child: Row(children: [
                      const Expanded(
                        child: Text('خيارات الطباعة والترقيم',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                      ),
                      Icon(_print ? Icons.expand_less : Icons.expand_more,
                          color: kTeal),
                    ]),
                  ),
                  if (_print) ...[
                    SwitchRow(
                      title: 'A4 واحدة',
                      subtitle: 'يصغّر الخط تلقائياً ليتسع الامتحان في صفحة.',
                      value: d.fitOnePage,
                      onChanged: (v) => setState(() => d.fitOnePage = v),
                    ),
                    SwitchRow(
                      title: 'الإجابة على ورقة الأسئلة نفسها',
                      subtitle: 'تُترك أسطر وفراغات للإجابة تحت الأسئلة.',
                      value: d.answerOnPaper,
                      onChanged: (v) => setState(() => d.answerOnPaper = v),
                    ),
                    SwitchRow(
                      title: 'بسم الله الرحمن الرحيم',
                      value: d.design.bismillah,
                      onChanged: (v) => setState(() => d.design.bismillah = v),
                    ),
                    SwitchRow(
                      title: 'إطار حول الصفحة',
                      value: d.design.border,
                      onChanged: (v) => setState(() => d.design.border = v),
                    ),
                    SwitchRow(
                      title: 'خط فاصل بين الأسئلة',
                      value: d.design.separator,
                      onChanged: (v) => setState(() => d.design.separator = v),
                    ),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Expanded(
                        child: Text('نموذج الورقة',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'إظهار/إخفاء حرف النموذج في الورقة',
                        icon: Icon(
                            d.header.model
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: d.header.model ? kTeal : kMuted),
                        onPressed: () => setState(
                            () => d.header.model = !d.header.model),
                      ),
                    ]),
                    if (!d.header.model)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Text(
                            'حرف النموذج مخفي من الورقة (يبقى بملف الإجابات فقط)',
                            style: TextStyle(fontSize: 12, color: kMuted)),
                      ),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      Pill(
                        label: 'A',
                        selected: !d.twoModels && d.model == 'A',
                        onTap: () => setState(() {
                          d.twoModels = false;
                          d.model = 'A';
                        }),
                      ),
                      Pill(
                        label: 'B',
                        selected: !d.twoModels && d.model == 'B',
                        onTap: () => setState(() {
                          d.twoModels = false;
                          d.model = 'B';
                        }),
                      ),
                      Pill(
                        label: 'A و B معاً',
                        selected: d.twoModels,
                        onTap: () => setState(() => d.twoModels = true),
                      ),
                    ]),
                  ],
                ]),
  ];

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return Listener(
        onPointerUp: (_) => Future.delayed(const Duration(milliseconds: 150), () {
          if (!mounted) return;
          _apply();
          widget.onChanged?.call();
        }),
        child: Column(children: _formItems()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('معلومات الورقة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('كلها قابلة للتعديل لاحقاً',
                  style: TextStyle(fontSize: 12, color: kMuted)),
            ]),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: _formItems(),
            ),
          ),
          BottomActions(children: [
            BigButton(
              label: widget.editing ? 'حفظ والعودة' : 'متابعة إلى الأسئلة',
              icon: widget.editing ? Icons.check : Icons.arrow_back,
              onPressed: _next,
            ),
          ]),
        ],
      ),
    );
  }
}
