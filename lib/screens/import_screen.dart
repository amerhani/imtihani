import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../importer.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'info_screen.dart';

/// استيراد أسئلة من PDF نصي أو ملف Word: يستخرج النص، تراجعه وتعدّله، ثم يتحول لأسئلة.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key, required this.draft});
  final ExamDraft draft;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final _c = TextEditingController();
  String _name = '';
  bool _busy = false;
  bool _picked = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'docx'],
        withData: true,
      );
      if (r == null || r.files.isEmpty) return;
      final f = r.files.first;
      final Uint8List? bytes = f.bytes;
      if (bytes == null) throw 'تعذّر قراءة الملف.';
      final ext = (f.extension ?? '').toLowerCase();
      final text = ext == 'pdf' ? Importer.fromPdf(bytes) : Importer.fromDocx(bytes);
      if (text.trim().isEmpty) {
        throw 'لم أجد نصاً داخل الملف. إن كان PDF مصوّراً (صورة) فهذا النوع غير مدعوم حالياً.';
      }
      _c.text = text;
      _name = f.name;
      _picked = true;
    } catch (e) {
      if (mounted) snack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// يعكس ترتيب الكلمات في كل سطر (علاج لنص PDF الذي يخرج معكوساً).
  void _reverse() {
    _c.text = _c.text
        .split('\n')
        .map((l) => l.split(' ').reversed.join(' '))
        .join('\n');
  }

  void _convert() {
    final d = widget.draft;
    final qs = Importer.parse(_c.text, d.subject);
    if (qs.isEmpty) {
      snack(context, 'لم أجد أسئلة في النص.');
      return;
    }
    d.autoMarks = false;
    d.questions = qs;
    d.customTitle = d.isEn ? 'First Month Exam' : 'امتحان الشهر الأول';
    d.totalMarks = 100;
    d.minutes = 120;
    d.autoDistribute();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => InfoScreen(draft: d)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استيراد من ملف')),
      body: Stack(children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text('ارفع ملف PDF نصي أو Word (.docx)',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
                'يستخرج التطبيق النص ويقسّمه لأسئلة وخيارات (س١، 1-، أ)). راجع النص هنا وعدّله، ثم حوّله لأسئلة تعدّلها بالمحرر.',
                style: TextStyle(fontSize: 14, color: kMuted, height: 1.6)),
            const SizedBox(height: 14),
            BigButton(
              label: _picked ? 'اختيار ملف آخر' : 'اختيار ملف',
              icon: Icons.upload_file,
              outlined: _picked,
              onPressed: _busy ? null : _pick,
            ),
            if (_picked) ...[
              const SizedBox(height: 14),
              Text(_name,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: kTeal)),
              const SizedBox(height: 8),
              TextField(
                controller: _c,
                maxLines: 16,
                minLines: 8,
                decoration: const InputDecoration(hintText: 'النص المستخرج'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                OutlinedButton.icon(
                  onPressed: () => setState(_reverse),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('عكس ترتيب الكلمات'),
                ),
              ]),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                    'إذا ظهرت الكلمات معكوسة (يحدث أحياناً مع PDF عربي) اضغط "عكس ترتيب الكلمات".',
                    style: TextStyle(fontSize: 13, color: kMuted)),
              ),
              const SizedBox(height: 14),
              BigButton(
                label: 'تحويل إلى أسئلة',
                icon: Icons.arrow_back,
                onPressed: _convert,
              ),
            ],
          ],
        ),
        if (_busy)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x66FFFFFF),
              child: Center(child: CircularProgressIndicator(color: kTeal)),
            ),
          ),
      ]),
    );
  }
}
