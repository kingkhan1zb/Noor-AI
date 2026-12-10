import 'package:flutter/material.dart';

import 'app.dart';
import 'bootstrap.dart';

Future<void> main() async {
  final appBootstrap = await bootstrap();
  runApp(NoorApp(bootstrap: appBootstrap));
}
