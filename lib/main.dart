import 'package:flutter/material.dart';
import 'src/api.dart';
import 'src/app.dart';
import 'src/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(ApiService());
  await store.init();
  runApp(BabyLifeApp(store: store));
}
