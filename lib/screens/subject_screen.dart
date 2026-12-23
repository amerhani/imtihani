import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'import_screen.dart';
import 'start_screen.dart';

/// (الاسم الظاهر، اسم المادة في الورقة، الرمز، ورقة إنكليزية؟)
const _subjects = <(String, String, String, bool)>[
  ('العربي', 'اللغة العربية', 'ض', false),
  ('الإنكليزي', 'English', 'E', true),
  ('الحاسوب', 'الحاسوب', '</>', false),
  ('الإسلامية', 'التربية الإسلامية', 'الله', false),
  ('الفيزياء', 'الفيزياء', 'F', false),
  ('الرياضيات', 'الرياضيات', 'Σ', false),
  ('الكيمياء', 'الكيمياء', 'H₂O', false),
  ('الأحياء', 'الأحياء', 'DNA', false),
  ('العلوم', 'العلوم', 'Sc', false),
  ('الاجتماعيات', 'الاجتماعيات', 'ج', false),
  ('مادة عامة', '', 'س', false),
];

/// الخطوة 2: اختيار المادة.
class SubjectScreen extends StatelessWidget {
  const SubjectScreen({super.key, required this.draft, this.mode});

  final ExamDraft draft;

  /// null: يتابع إلى «كيف تبدأ؟»، 'blank': ورقة فارغة مباشرة، 'template': القوالب مباشرة.
  final String? mode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء جديد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Row(children: [
            Expanded(child: StepBar(step: 1)),
            SizedBox(width: 12),
            Text('الخطوة 1 من 3',
                style: TextStyle(fontSize: 13, color: kMuted)),
          ]),
          const SizedBox(height: 14),
          const Text('اختر المادة',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('تتكيّف أدوات الكتابة مع المادة، وتبقى الأدوات الأخرى متاحة عند الحاجة.',
              style: TextStyle(fontSize: 14, color: kMuted, height: 1.6)),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.3,
            children: [
              for (final s in _subjects)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      draft.subject = s.$2;
                      draft.lang = s.$4 ? 'en' : 'ar';
                      if (mode == 'import') {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => ImportScreen(draft: draft)));
                        return;
                      }
                      if (mode != null) {
                        StartScreen.go(context, draft,
                            sample: mode == 'template');
                        return;
                      }
                      Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => StartScreen(draft: draft)));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kLine),
                      ),
                      child: Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                              color: kTealBg, shape: BoxShape.circle),
                          child: FittedBox(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Text(s.$3,
                                  style: const TextStyle(
                                      color: kTeal,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(s.$1,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
