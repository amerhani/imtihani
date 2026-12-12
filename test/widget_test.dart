import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:imtihani/main.dart';
import 'package:imtihani/state.dart';

void main() {
  testWidgets('الشاشة الرئيسية تظهر وفيها إنشاء جديد', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const ImtihaniApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('إنشاء جديد'), findsOneWidget);
    expect(find.text('مستنداتي'), findsOneWidget);
  });
}
