import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// الدخول بحساب Google متاح في تطبيق أندرويد (في المتصفح يكتب الزبون إيميله).
bool get googleLoginAvailable =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// يفتح قائمة حسابات Google الموجودة في الهاتف ويرجع إيميل الحساب المختار،
/// أو null إذا ألغى الزبون. يرمي PlatformException عند خطأ في الإعداد.
Future<String?> pickGoogleEmail() async {
  final g = GoogleSignIn(scopes: const ['email']);
  try {
    // حتى تظهر قائمة اختيار الحساب في كل مرة بدل الدخول التلقائي بآخر حساب.
    await g.signOut();
  } catch (_) {}
  final acc = await g.signIn();
  return acc?.email;
}
