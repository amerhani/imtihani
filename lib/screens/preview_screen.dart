import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../pdf_builder.dart';
import '../state.dart';
import '../widgets/email_gate.dart';

/// معاينة ملف PDF قبل التصدير. تتبع حجم الخط المختار.
class PreviewScreen extends StatelessWidget {
  const PreviewScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final pt = st.paperFontPt;
    final logo = st.logoB64;
    return Scaffold(
      appBar: AppBar(title: const Text('معاينة الورقة')),
      body: PdfPreview(
        // يُعاد بناء الملف عند تغيّر حجم الخط.
        key: ValueKey(pt),
        build: (_) => PdfBuilder(draft, fontPt: pt, logoB64: logo).build(),
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowSharing: false,
        allowPrinting: false,
        actions: [
          PdfPreviewAction(
            icon: const Icon(Icons.print),
            onPressed: (ctx, build, fmt) async {
              if (!await requireEmail(ctx)) return;
              await Printing.layoutPdf(
                  onLayout: build, name: '${draft.titleText} ${draft.subject}');
            },
          ),
          PdfPreviewAction(
            icon: const Icon(Icons.share),
            onPressed: (ctx, build, fmt) async {
              if (!await requireEmail(ctx)) return;
              final bytes = await build(fmt);
              await Printing.sharePdf(
                  bytes: bytes,
                  filename: '${draft.titleText} ${draft.subject}.pdf');
            },
          ),
        ],
        pdfFileName: '${draft.titleText} ${draft.subject}.pdf',
        loadingWidget: const CircularProgressIndicator(),
        onError: (context, error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('تعذّر عرض الورقة: $error', textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
