import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'features/jornada/jornada_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // O app é usado em pé, andando pelo pátio.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('pt_BR');
  final prefs = await SharedPreferences.getInstance();
  final temJornada = prefs.getString('jornada_inicio') != null;

  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: PatioApp(router: criarRouter(temJornada: temJornada)),
    ),
  );
}

class PatioApp extends StatelessWidget {
  const PatioApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Pátio SP06',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarras,
        child: child!,
      ),
    );
  }
}
