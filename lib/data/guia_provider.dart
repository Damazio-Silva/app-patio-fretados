import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'guia.dart';

/// Carrega o guia do pátio uma vez, a partir do JSON em assets.
final guiaProvider = FutureProvider<Guia>((ref) async {
  final texto = await rootBundle.loadString('assets/data/guia_sp06.json');
  return Guia.fromJsonString(texto);
});
