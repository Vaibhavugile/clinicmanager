
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase.
  await FirebaseService.initialize();

  // Launch ClinicOS.
  runApp(
    const ClinicOSApp(),
  );
}
