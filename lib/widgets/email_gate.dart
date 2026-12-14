import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../cloud.dart';
import '../google_login.dart';
import '../theme.dart';

/// يطلب إيميل الزبون مرة واحدة قبل الطباعة أو المشاركة أو الحفظ.
/// يرجع true إذا يمكن المتابعة.
Future<bool> requireEmail(BuildContext context) async {
  final cloud = context.read<Cloud>();
  if (!cloud.enabled || cloud.signedIn) return true;
  final ctl = TextEditingController();
  String? err;
  var busy = false;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: const Text('اكتب إيميلك للمتابعة'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'مرة واحدة فقط، بدون رمز ولا كلمة سر. نستعمله لمعرفة عدد مستخدمي التطبيق وإبلاغك بالتحديثات.',
              style: TextStyle(fontSize: 13, color: kMuted)),
          const SizedBox(height: 12),
          if (googleLoginAvailable) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        set(() {
                          busy = true;
                          err = null;
                        });
                        try {
                          final em = await pickGoogleEmail();
                          if (em == null) {
                            set(() => busy = false);
                            return;
                          }
                          final e = await cloud.join(em);
                          if (e == null) {
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } else {
                            set(() {
                              busy = false;
                              err = e;
                            });
                          }
                        } on PlatformException catch (x) {
                          set(() {
                            busy = false;
                            err =
                                'تعذّر الدخول بحساب Google (${x.code}). اكتب إيميلك يدوياً.';
                          });
                        }
                      },
                icon: const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                label: const Text('المتابعة بحساب Google'),
              ),
            ),
            const SizedBox(height: 12),
            const Text('أو اكتب إيميلك:',
                style: TextStyle(fontSize: 13, color: kMuted)),
            const SizedBox(height: 4),
          ],
          // AutofillHints.email: يقترح الهاتف (أو المتصفح) الإيميل المحفوظ فيه بلمسة واحدة.
          AutofillGroup(
            child: TextField(
              controller: ctl,
              autofocus: !googleLoginAvailable,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                  hintText: 'name@gmail.com',
                  errorText: err),
            ),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    set(() {
                      busy = true;
                      err = null;
                    });
                    final e = await cloud.join(ctl.text);
                    if (e == null) {
                      TextInput.finishAutofillContext();
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } else {
                      set(() {
                        busy = false;
                        err = e;
                      });
                    }
                  },
            child: const Text('متابعة'),
          ),
        ],
      ),
    ),
  );
  ctl.dispose();
  return ok == true;
}
