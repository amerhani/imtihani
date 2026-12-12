import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'info_screen.dart';

/// الخطوة 2: كيف تبدأ؟ ورقة فارغة أو قالب تجريبي.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.draft});

  final ExamDraft draft;

  void _go(BuildContext context, {required bool sample}) {
    final d = draft;
    d.autoMarks = false;
    d.questions = sample ? _sample(d) : [ExamQuestion()];
    for (final q in d.questions) {
      for (final b in q.branches) {
        if (!sample) b.marks = 0;
      }
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => InfoScreen(draft: d)));
  }

  List<ExamQuestion> _sample(ExamDraft d) {
    Question q(QType t, String text,
            {List<String> options = const [], int correct = 0, String answer = ''}) =>
        Question(
            id: newId(),
            text: text,
            type: t,
            subject: d.subject,
            options: options,
            correct: correct,
            answer: answer);
    if (d.isEn) {
      return [
        ExamQuestion(title: 'Q1', branches: [
          Branch(type: QType.mcq, marks: 4, picked: [
            q(QType.mcq, 'The capital of Iraq is:',
                options: ['Baghdad', 'Basra', 'Mosul', 'Erbil']),
          ]),
        ]),
        ExamQuestion(branches: [
          Branch(type: QType.trueFalse, marks: 3, picked: [
            q(QType.trueFalse, 'The sun rises in the west.', answer: 'خطأ'),
          ]),
        ]),
        ExamQuestion(branches: [
          Branch(type: QType.fillBlank, marks: 3, picked: [
            q(QType.fillBlank, 'Shatt al-Arab is located in ........'),
          ]),
        ]),
      ];
    }
    return [
      ExamQuestion(branches: [
        Branch(type: QType.mcq, marks: 4, picked: [
          q(QType.mcq, 'عاصمة العراق هي:',
              options: ['بغداد', 'البصرة', 'الموصل', 'أربيل']),
        ]),
      ]),
      ExamQuestion(branches: [
        Branch(type: QType.trueFalse, marks: 3, picked: [
          q(QType.trueFalse, 'تشرق الشمس من الغرب.', answer: 'خطأ'),
        ]),
      ]),
      ExamQuestion(branches: [
        Branch(type: QType.fillBlank, marks: 3, picked: [
          q(QType.fillBlank, 'يقع شط العرب في مدينة ........'),
        ]),
      ]),
    ];
  }

  Widget _card(BuildContext context, String title, String sub, IconData icon,
      VoidCallback on) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: on,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kLine)),
            child: Row(children: [
              IconBox(icon: icon, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(sub,
                          style: const TextStyle(
                              fontSize: 13, color: kMuted, height: 1.5)),
                    ]),
              ),
              const Icon(Icons.chevron_left, color: kMuted),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء جديد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Row(children: [
            Expanded(child: StepBar(step: 2)),
            SizedBox(width: 12),
            Text('الخطوة 2 من 3',
                style: TextStyle(fontSize: 13, color: kMuted)),
          ]),
          const SizedBox(height: 14),
          const Text('كيف تبدأ؟',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _card(context, 'ورقة فارغة', 'ابدأ بالكتابة مباشرة، والترقيم والتنسيق تلقائي.',
              Icons.note_add_outlined, () => _go(context, sample: false)),
          _card(context, 'من قالب تجريبي', 'مثال جاهز للمادة تعدّله كما تشاء.',
              Icons.auto_awesome_outlined, () => _go(context, sample: true)),
        ],
      ),
    );
  }
}
