import 'package:hive_flutter/hive_flutter.dart';

Future<void>? _initialization;

Future<Box<dynamic>> openLocalHiveBox(String name) async {
  if (Hive.isBoxOpen(name)) return Hive.box(name);
  try {
    await (_initialization ??= Hive.initFlutter());
  } catch (_) {
    _initialization = null;
    rethrow;
  }
  return Hive.openBox(name);
}
