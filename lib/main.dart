import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'cloud.dart';
import 'screens/home_shell.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.create();
  final cloud = await Cloud.create(await SharedPreferences.getInstance());
  try {
    cloud.touch();
  } catch (_) {}
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<Cloud>.value(value: cloud),
      ],
      child: const ImtihaniApp(),
    ),
  );
}

class ImtihaniApp extends StatelessWidget {
  const ImtihaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    final factor = context.select<AppState, double>((s) => s.appTextFactor);
    return MaterialApp(
      title: 'امتحاني',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        // على الحاسوب تبقى الواجهة في عمود بعرض مريح بدل التمدد على كامل الشاشة.
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(factor)),
          child: ColoredBox(
            color: kBg,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      home: const HomeShell(),
    );
  }
}
