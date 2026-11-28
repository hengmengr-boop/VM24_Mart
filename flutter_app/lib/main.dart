import 'package:flutter/material.dart';

import 'app.dart';
import 'app_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(App(services: AppServices.create()));
}
