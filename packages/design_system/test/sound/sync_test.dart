import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

/// Problemas de sincronia de um som (FR-015): evento a mais de 50 ms do marco, marco com som
/// sem evento, ou evento sobrando.
List<String> syncProblems(SoundCue cue, List<({String name, int ms})> events, {AnimationTimeline? timeline}) {
  final t = timeline ?? cue.timeline;
  final problems = <String>[];
  final names = {for (final e in events) e.name};
  for (final m in cue.soundMarks) {
    if (!names.contains(m)) problems.add('${cue.id}: falta som no marco "$m"');
  }
  for (final e in events) {
    if (!cue.soundMarks.contains(e.name)) {
      problems.add('${cue.id}: som sobrando em "${e.name}"');
      continue;
    }
    if (t == null) continue;
    final diff = (e.ms - t.msOf(e.name)).abs();
    if (diff > 50) problems.add('${cue.id}: "${e.name}" som em ${e.ms} ms × animação em ${t.msOf(e.name)} ms');
  }
  return problems;
}

/// 012 FR-015 e SC-008 (009 FR-006, na onda 8): os eventos gravados pelo gerador no manifest × os
/// marcos da `AnimationTimeline`, lidos de forma independente, com ±50 ms.
void main() {
  final manifest = jsonDecode(File('assets/sounds/manifest.json').readAsStringSync()) as Map<String, dynamic>;
  final sounds = manifest['sounds'] as Map<String, dynamic>;

  List<({String name, int ms})> eventsOf(String id) => [
        for (final e in ((sounds[id] as Map)['events'] as List).cast<Map>()) (name: e['name'] as String, ms: e['ms'] as int),
      ];

  test('todo som de tela do catálogo existe e cai no marco da animação (±50 ms)', () {
    final problems = <String>[];
    for (final cue in SoundCatalog.cues) {
      if (!sounds.containsKey(cue.id)) {
        problems.add('${cue.id}: arquivo ausente');
        continue;
      }
      problems.addAll(syncProblems(cue, eventsOf(cue.id)));
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('atraso proposital em qualquer animação faz o teste falhar (SC-008)', () {
    final cue = SoundCatalog.of('server_down')!;
    final late = AnimationTimeline(
      durationMs: cue.timeline!.durationMs,
      marks: [for (final m in cue.timeline!.marks) TimelineMark(m.name, m.name == 'cup_hits' ? m.ms + 1156 : m.ms)],
    );
    expect(syncProblems(cue, eventsOf('server_down'), timeline: late), isNotEmpty);
    final missing = eventsOf('coffee_spilled').where((e) => e.name != 'cup_hits').toList();
    expect(syncProblems(SoundCatalog.of('coffee_spilled')!, missing), isNotEmpty);
  });

  test('70 toques (7 locais × 10 tipos), curtos e mais baixos que as telas', () {
    for (final local in SoundLocal.values) {
      for (final kind in TapKind.values) {
        final id = AppSounds.tapId(local, kind);
        final s = sounds[id] as Map?;
        expect(s, isNotNull, reason: id);
        expect(s!['durationMs'] as int, lessThanOrEqualTo(800), reason: '$id: toque + cauda');
        expect(File('assets/sounds/$id.wav').existsSync(), isTrue, reason: id);
      }
    }
    final loudestTap = [for (final e in sounds.values) if (e['kind'] == 'tap') e['peakDb'] as num].reduce((a, b) => a > b ? a : b);
    final loudestScreen = [for (final e in sounds.values) if (e['kind'] == 'screen') e['peakDb'] as num].reduce((a, b) => a > b ? a : b);
    expect(loudestTap, lessThan(loudestScreen - 6), reason: 'toque bem abaixo das telas');
  });

  test('telas até 3,2 s; ataque suave (sem salto nos 3 ms iniciais)', () {
    for (final e in sounds.entries) {
      final m = e.value as Map;
      if (m['kind'] == 'screen') expect(m['durationMs'] as int, lessThanOrEqualTo(3200), reason: e.key);
      final bytes = File('assets/sounds/${e.key}.wav').readAsBytesSync();
      final data = ByteData.sublistView(bytes, 44);
      var peak = 0, early = 0;
      for (var i = 0; i < data.lengthInBytes ~/ 2; i++) {
        final v = data.getInt16(i * 2, Endian.little).abs();
        if (v > peak) peak = v;
        if (i < 22 && v > early) early = v; // 1º ms a 22 050 Hz: com ataque ≥ 3 ms, ainda abaixo da metade
      }
      expect(early, lessThan(peak * .5 + 1), reason: '${e.key}: estalo no início');
    }
  });
}
