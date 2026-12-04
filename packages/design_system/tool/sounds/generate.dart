import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'recipes.dart';
import 'synth.dart';

/// Gera os sons do app (012) a partir das receitas da prévia 04: 70 toques (`tap_<local>_<tipo>`)
/// e os sons de tela, em `assets/sounds/`, com o `manifest.json` (duração, pico e eventos).
///
/// Rode dentro de `packages/design_system`: `dart run tool/sounds/generate.dart`.
/// Mesma semente por id → o mesmo arquivo a cada execução.
void main() {
  final dir = Directory('assets/sounds')..createSync(recursive: true);
  final rendered = <String, (Float64List, List<({String name, int ms})>, String)>{};

  int seedOf(String id) => id.codeUnits.fold(17, (a, c) => (a * 31 + c) & 0x7fffffff);

  for (final local in families.keys) {
    for (final type in tapTypes.keys) {
      final id = 'tap_${local}_$type';
      final s = Synth(seconds: 1.0, seed: seedOf(id));
      tap(s, local, type);
      rendered[id] = (s.render(), s.events, 'tap');
    }
  }
  for (final e in screens.entries) {
    final s = Synth(seconds: e.value.$1, seed: seedOf(e.key));
    e.value.$2(s);
    rendered[e.key] = (s.render(), s.events, 'screen');
  }

  // Um ganho só para todos (−1 dBFS no som mais alto): mantém a diferença de volume entre os
  // toques e as telas que a prévia já tem.
  var peak = 0.0;
  for (final r in rendered.values) {
    for (final v in r.$1) {
      peak = math.max(peak, v.abs());
    }
  }
  final gain = math.pow(10, -1 / 20) / peak;

  final manifest = <String, Object?>{};
  for (final e in rendered.entries) {
    final file = File('${dir.path}/${e.key}.wav');
    final ms = writeWav(file, e.value.$1, gain);
    var p = 0.0;
    for (final v in e.value.$1) {
      p = math.max(p, v.abs() * gain);
    }
    manifest[e.key] = {
      'kind': e.value.$3,
      'durationMs': ms,
      'peakDb': double.parse((20 * math.log(p) / math.ln10).toStringAsFixed(1)),
      'events': [for (final ev in e.value.$2) {'name': ev.name, 'ms': ev.ms}],
    };
  }
  File('${dir.path}/manifest.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
    'generatedBy': 'packages/design_system/tool/sounds/generate.dart (receitas da prévia 04)',
    'license': 'CC0 (criação do projeto)',
    'sampleRate': Synth.rate,
    'sounds': manifest,
  }));
  stdout.writeln('${rendered.length} sons gerados em ${dir.path}');
}
