import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait orientation.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // TODO: Initialize flutter_rust_bridge when FFI is wired.
  // await RustLib.init();

  final sharedPreferences = await SharedPreferences.getInstance();

  runApp(App(sharedPreferences: sharedPreferences));
}
