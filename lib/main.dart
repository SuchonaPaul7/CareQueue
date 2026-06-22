import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/supabase_config.dart';
import 'core/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  await SupabaseConfig.initialize();

  runApp(const CareQueueApp());
}

class CareQueueApp extends StatelessWidget {
  const CareQueueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CareQueue',
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,

    );
  }
}