import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:imtihani/main.dart';
import 'package:imtihani/state.dart';
import 'package:imtihani/cloud.dart';

void main() {
  testWidgets('الشاشة الرئيسية تظهر وفيها إنشاء جديد', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    final cloud = await Cloud.create(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppState>.value(value: state),
          ChangeNotifierProvider<Cloud>.value(value: cloud),
        ],
        child: const ImtihaniApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ورقة فارغة'), findsOneWidget);
    expect(find.textContaining('أوراقي'), findsOneWidget);
  });
}
