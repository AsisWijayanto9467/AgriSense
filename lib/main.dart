import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'app/app.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/my_plant/presentation/providers/plant_provider.dart';
import 'package:firebase_app_check/firebase_app_check.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('STEP 1: Memulai Firebase');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint('STEP 2: Firebase berhasil');

  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
  );

  debugPrint('STEP 3: App Check berhasil diaktifkan');

  try {
    debugPrint('STEP 4: Meminta App Check token');

    final token = await FirebaseAppCheck.instance.getToken(true);

    debugPrint(
      'STEP 5: Token ${token == null ? "NULL" : "BERHASIL DIPEROLEH"}',
    );
  } catch (e, stack) {
    debugPrint('APP CHECK ERROR: $e');
    debugPrint('$stack');
  }

  debugPrint('STEP 6: Menjalankan aplikasi');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PlantProvider()),
      ],
      child: const App(),
    ),
  );
}
