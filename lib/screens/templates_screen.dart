import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import 'info_screen.dart';

/// نموذج قالب: اسمه، درجته، زمنه، وعدد فقرات كل سؤال.
class _Tpl {
  const _Tpl(this.title, this.kind, this.marks, this.minutes, this.items,
      this.withExplain);
  final String title;
  final String kind;
  final int marks;
  final int minutes;
  final int items;
  final bool withExplain;
}

const _tpls = [
  _Tpl('اختبار يومي', 'يومي', 10, 15, 2, false),
  _Tpl('امتحان شهري', 'شهري', 25, 45, 3, false),
  _Tpl('امتحان نصف السنة', 'نصف السنة', 50, 60, 4, true),
  _Tpl('امتحان نهائي', 'نهائي', 100, 120, 5, true),
];

class _Bank {
  const _Bank(this.mcq, this.tf, this.fill, this.explain);
  final List<(String, List<String>)> mcq;
  final List<(String, String)> tf;
  final List<String> fill;
  final List<String> explain;
}

const _generic = _Bank(
  [
    ('عاصمة العراق هي:', ['بغداد', 'البصرة', 'الموصل', 'أربيل']),
    ('أكبر مدينة عراقية على الخليج العربي:', ['البصرة', 'النجف', 'كربلاء', 'كركوك']),
    ('عدد أيام الأسبوع:', ['٥', '٦', '٧', '٨']),
    ('نهر دجلة يصب في:', ['شط العرب', 'الفرات', 'الزاب', 'ديالى']),
    ('الشمس نجم أم كوكب؟', ['نجم', 'كوكب', 'قمر', 'مذنب']),
  ],
  [
    ('تشرق الشمس من الغرب.', 'خطأ'),
    ('العراق بلد عربي.', 'صح'),
    ('الماء يغلي عند ١٠٠ درجة مئوية.', 'صح'),
    ('عدد أيام السنة ٣٠٠ يوماً.', 'خطأ'),
    ('الأرض تدور حول الشمس.', 'صح'),
  ],
  [
    'يقع شط العرب في مدينة ........',
    'عاصمة العراق ........',
    'عدد أيام الأسبوع ........ أيام.',
    'يدور القمر حول ........',
    'فصل الصيف أشد الفصول ........',
  ],
  ['علّل: يحتاج الإنسان إلى الماء.', 'اشرح: أهمية العلم.'],
);

const _math = _Bank(
  [
    ('ناتج ٧ × ٦ =', ['٤٢', '٣٦', '٤٨', '٤٠']),
    ('ناتج {1|2} + {1|4} =', ['{3|4}', '{2|6}', '{1|8}', '{1|2}']),
    ('√{81} =', ['٧', '٨', '٩', '١٠']),
    ('مجموع زوايا المثلث:', ['١٨٠°', '٩٠°', '٣٦٠°', '٢٧٠°']),
    ('٢^{3} =', ['٦', '٨', '٩', '١٢']),
  ],
  [
    ('العدد ١٧ عدد أولي.', 'صح'),
    ('المربع له ثلاثة أضلاع.', 'خطأ'),
    ('٥ × ٠ = ٥', 'خطأ'),
    ('{1|2} = ٠٫٥', 'صح'),
    ('الزاوية القائمة قياسها ٩٠°', 'صح'),
  ],
  [
    'ناتج ١٢ + ٨ = ........',
    'مساحة المستطيل = الطول × ........',
    'العدد الذي يقبل القسمة على ٢ يسمى عدداً ........',
    'محيط المربع طول ضلعه ٥ سم = ........ سم',
    '٣٦ ÷ ٦ = ........',
  ],
  ['حلّ المعادلة: س + ٥ = ١٢', 'احسب مساحة مستطيل طوله ٨ سم وعرضه ٥ سم.'],
);

const _computer = _Bank(
  [
    ('وحدة الإدخال في الحاسوب:', ['لوحة المفاتيح', 'الشاشة', 'الطابعة', 'السماعة']),
    ('عقل الحاسوب هو:', ['المعالج', 'الفأرة', 'الشاشة', 'الذاكرة المؤقتة']),
    ('من برامج معالجة النصوص:', ['Word', 'Paint', 'Excel', 'Chrome']),
    ('امتداد ملف الصورة الشائع:', ['jpg', 'exe', 'mp3', 'txt']),
    ('وحدة قياس سعة التخزين:', ['بايت', 'هرتز', 'واط', 'متر']),
  ],
  [
    ('الشاشة من وحدات الإخراج.', 'صح'),
    ('الفأرة من وحدات الإخراج.', 'خطأ'),
    ('الإنترنت شبكة عالمية.', 'صح'),
    ('Excel برنامج لمعالجة الصور.', 'خطأ'),
    ('المعالج يُسمى CPU.', 'صح'),
  ],
  [
    'تُستخدم الطابعة لـ ........ الملفات على الورق.',
    'يُعد ........ من وحدات الإدخال.',
    'برنامج ........ يستخدم لإنشاء الجداول والحسابات.',
    'كلمة ........ تحمي حسابك من الدخول غير المصرح.',
    'أصغر وحدة معلومات في الحاسوب هي ........',
  ],
  ['عدّد ثلاث وحدات إدخال.', 'اشرح الفرق بين الذاكرة الدائمة والمؤقتة.'],
);

const _english = _Bank(
  [
    ('She ____ to school every day.', ['goes', 'go', 'going', 'gone']),
    ('I have ____ apple.', ['an', 'a', 'the', 'two']),
    ('They ____ playing now.', ['are', 'is', 'am', 'was']),
    ('The opposite of "big" is:', ['small', 'tall', 'long', 'fast']),
    ('Choose the plural of "child":', ['children', 'childs', 'childes', 'child']),
  ],
  [
    ('The sun rises in the west.', 'خطأ'),
    ('A week has seven days.', 'صح'),
    ('"Cat" is a verb.', 'خطأ'),
    ('Baghdad is the capital of Iraq.', 'صح'),
    ('Fish can fly.', 'خطأ'),
  ],
  [
    'My name ........ Ali.',
    'He ........ a book yesterday. (read)',
    'There are ........ days in a week.',
    'She is ........ than her sister. (tall)',
    'We ........ football on Fridays. (play)',
  ],
  ['Write about your family in four lines.', 'Write a paragraph about your favourite hobby.'],
);

const _arabic = _Bank(
  [
    ('جمع كلمة "كتاب":', ['كتب', 'كتابات', 'كاتبون', 'مكاتب']),
    ('الفعل في جملة "كتب الطالب الدرس":', ['كتب', 'الطالب', 'الدرس', 'لا شيء']),
    ('ضد كلمة "قوي":', ['ضعيف', 'سريع', 'كبير', 'طويل']),
    ('المبتدأ مرفوع بـ:', ['الابتداء', 'الفاعلية', 'الجر', 'النصب']),
    ('مفرد "رجال":', ['رجل', 'رجلان', 'رجولة', 'مرجل']),
  ],
  [
    ('الفاعل يكون مرفوعاً دائماً.', 'صح'),
    ('"في" حرف جر.', 'صح'),
    ('المفعول به مرفوع دائماً.', 'خطأ'),
    ('الاسم قسمٌ من أقسام الكلام.', 'صح'),
    ('الفعل الماضي يدل على المستقبل.', 'خطأ'),
  ],
  [
    'الفاعل في الجملة الفعلية يكون ........',
    'جمع "طالب" ........',
    'أقسام الكلام: اسم وفعل و........',
    'علامة رفع الفاعل ........',
    'مضارع "كتب" ........',
  ],
  ['أعرب ما تحته خط: ذهب الطالبُ إلى المدرسة.', 'علّل: رفع الفاعل.'],
);

const _islamic = _Bank(
  [
    ('عدد أركان الإسلام:', ['٥', '٦', '٤', '٧']),
    ('أول سورة في المصحف:', ['الفاتحة', 'البقرة', 'الإخلاص', 'الناس']),
    ('عدد الصلوات المفروضة في اليوم:', ['٥', '٣', '٦', '٤']),
    ('شهر الصيام:', ['رمضان', 'شعبان', 'محرم', 'رجب']),
    ('قبلة المسلمين:', ['الكعبة المشرفة', 'المسجد الأقصى', 'المسجد النبوي', 'قباء']),
  ],
  [
    ('الصلاة عماد الدين.', 'صح'),
    ('الحج ركن من أركان الإسلام.', 'صح'),
    ('الصيام في شهر شوال.', 'خطأ'),
    ('الزكاة تؤخذ من الفقراء.', 'خطأ'),
    ('القرآن الكريم آخر الكتب السماوية.', 'صح'),
  ],
  [
    'أركان الإسلام ........',
    'نزل القرآن الكريم على سيدنا ........',
    'الصلاة الوسطى هي صلاة ........',
    'عدد سور القرآن الكريم ........',
    'يبدأ الأذان بقول ........',
  ],
  ['علّل: وجوب الصلاة.', 'اشرح: فضل بر الوالدين.'],
);

_Bank _bankFor(String subject) {
  final s = subject.trim();
  if (s.contains('رياضيات')) return _math;
  if (s.contains('حاسوب')) return _computer;
  if (s == 'English') return _english;
  if (s.contains('عربي') || s.contains('العربية')) return _arabic;
  if (s.contains('إسلام') || s.contains('اسلام')) return _islamic;
  return _generic;
}

/// يبني أسئلة القالب بحسب المادة.
List<ExamQuestion> _buildTemplate(ExamDraft d, _Tpl t) {
  final bank = _bankFor(d.subject);
  Question q(QType ty, String text,
          {List<String> options = const [], String answer = ''}) =>
      Question(
          id: newId(),
          text: text,
          type: ty,
          subject: d.subject,
          options: options,
          correct: 0,
          answer: answer);
  final n = t.items;
  final qs = <ExamQuestion>[
    ExamQuestion(branches: [
      Branch(type: QType.mcq, picked: [
        for (var i = 0; i < n; i++)
          q(QType.mcq, bank.mcq[i % bank.mcq.length].$1,
              options: bank.mcq[i % bank.mcq.length].$2),
      ]),
    ]),
    ExamQuestion(branches: [
      Branch(type: QType.trueFalse, picked: [
        for (var i = 0; i < n; i++)
          q(QType.trueFalse, bank.tf[i % bank.tf.length].$1,
              answer: bank.tf[i % bank.tf.length].$2),
      ]),
    ]),
    ExamQuestion(branches: [
      Branch(type: QType.fillBlank, picked: [
        for (var i = 0; i < n; i++)
          q(QType.fillBlank, bank.fill[i % bank.fill.length]),
      ]),
    ]),
    if (t.withExplain)
      ExamQuestion(branches: [
        Branch(type: QType.explain, picked: [
          for (final e in bank.explain) q(QType.explain, e),
        ]),
      ]),
  ];
  return qs;
}

/// قوالب مقترحة للمادة المختارة.
class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key, required this.draft});

  final ExamDraft draft;

  void _use(BuildContext context, _Tpl t) {
    final d = draft;
    d.questions = _buildTemplate(d, t);
    d.kind = t.kind;
    d.customTitle = '';
    d.totalMarks = t.marks;
    d.minutes = t.minutes;
    d.autoMarks = true;
    d.autoDistribute();
    d.autoMarks = false;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => InfoScreen(draft: d)));
  }

  @override
  Widget build(BuildContext context) {
    final subj = draft.subject.isEmpty ? 'المادة' : draft.subject;
    return Scaffold(
      appBar: AppBar(title: const Text('قوالب مقترحة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text('قوالب $subj',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('اختر قالباً جاهزاً بأسئلة نموذجية ثم عدّلها كما تشاء.',
              style: TextStyle(fontSize: 14, color: kMuted, height: 1.6)),
          const SizedBox(height: 14),
          for (final t in _tpls)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _use(context, t),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kLine)),
                    child: Row(children: [
                      const Icon(Icons.description_outlined,
                          color: kTeal, size: 30),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.title,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(
                                  '${t.marks} درجة · ${t.minutes} دقيقة · ${t.withExplain ? 4 : 3} أسئلة',
                                  style: const TextStyle(
                                      fontSize: 13, color: kMuted)),
                            ]),
                      ),
                      const Icon(Icons.chevron_left, color: kMuted),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
