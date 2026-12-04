import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Síntese offline dos sons (012 research R2): as mesmas peças da prévia 04 (osciladores com
/// entrada suave e queda exponencial, ruído filtrado, eco curto de cafeteria, passa-baixa e
/// compressor), escritas em Dart puro para gerar arquivos WAV.
class Synth {
  Synth({required this.seconds, required int seed}) : random = math.Random(seed) {
    final n = (seconds * rate).ceil();
    dry = Float64List(n);
    wet = Float64List(n);
  }

  static const rate = 22050;
  final double seconds;
  final math.Random random;
  late final Float64List dry;
  late final Float64List wet;

  /// Eventos do som, para o teste de sincronia (FR-015): nome → instante em ms.
  final events = <({String name, int ms})>[];

  void mark(String name, double t) => events.add((name: name, ms: (t * 1000).round()));

  int _i(double t) => (t * rate).round().clamp(0, dry.length);

  void _out(int i, double v, double send) {
    if (i < 0 || i >= dry.length) return;
    dry[i] += v;
    wet[i] += v * send;
  }

  /// Nota com entrada suave (ataque linear) e queda natural (exponencial), como o `osc` da prévia.
  void osc(double f, double t, double peak, double atk, double dec,
      {String type = 'sine', double? f2, double? glide, double send = .28}) {
    final start = _i(t), end = _i(t + atk + dec + .05);
    final g = glide ?? dec;
    var phase = 0.0;
    for (var i = start; i < end; i++) {
      final dt = i / rate - t;
      final freq = f2 == null ? f : (dt >= g ? f2 : f * math.pow(f2 / f, dt / g));
      phase += freq / rate;
      phase -= phase.floorToDouble();
      final s = switch (type) {
        'triangle' => 4 * (phase - .5).abs() - 1,
        'sawtooth' => 2 * phase - 1,
        'square' => phase < .5 ? 1.0 : -1.0,
        _ => math.sin(2 * math.pi * phase),
      };
      _out(i, s * _envelope(dt, peak, atk, dec), send);
    }
  }

  static double _envelope(double dt, double peak, double atk, double dec) {
    if (dt < 0) return 0;
    if (dt < atk) return peak * dt / atk;
    final k = (dt - atk) / dec;
    if (k >= 1) return 0;
    return peak * math.pow(.0001 / peak, k);
  }

  /// Ruído filtrado (líquido, vapor, grãos), como o `nz` da prévia: entrada suave, filtro com
  /// varredura de frequência, volume em degraus opcionais e queda exponencial.
  void nz(double t, double peak, double atk, double dec,
      {String type = 'lowpass',
      double f = 800,
      double? f2,
      double q = .7,
      double send = .3,
      double sustain = 0,
      List<(double, double)>? steps}) {
    final endT = t + atk + sustain + dec;
    final start = _i(t), end = _i(endT + .05);
    final filter = _Biquad(type, q);
    // Pontos do volume (tempo relativo, valor), como a automação do WebAudio.
    final points = <(double, double)>[(0, 0), (atk, peak)];
    if (steps != null) {
      for (final (dt, k) in steps) {
        points.add((dt, peak * k));
      }
    } else {
      points.add((atk + sustain, peak));
    }
    final lastT = points.last.$1, lastV = math.max(points.last.$2, .0001);
    final total = endT - t;
    for (var i = start; i < end; i++) {
      final dt = i / rate - t;
      final freq = f2 == null ? f : f * math.pow(f2 / f, (dt / total).clamp(0, 1));
      filter.set(freq);
      final x = filter.process(random.nextDouble() * 2 - 1);
      double v;
      if (dt >= lastT) {
        final k = (dt - lastT) / (total - lastT);
        v = k >= 1 ? 0 : lastV * math.pow(.0001 / lastV, k);
      } else {
        v = 0;
        for (var p = 1; p < points.length; p++) {
          if (dt <= points[p].$1) {
            final (t0, v0) = points[p - 1];
            final (t1, v1) = points[p];
            v = t1 == t0 ? v1 : v0 + (v1 - v0) * (dt - t0) / (t1 - t0);
            break;
          }
        }
      }
      _out(i, x * v, send);
    }
  }

  /// Mistura final: seco + eco curto (Schroeder ~0,7 s, R2), passa-baixa 6 kHz e compressor.
  Float64List render() {
    final reverb = _schroeder(wet);
    final out = Float64List(dry.length);
    final lp = _Biquad('lowpass', .5)..set(6000);
    final comp = _Compressor();
    for (var i = 0; i < out.length; i++) {
      out[i] = comp.process(lp.process(dry[i] + reverb[i] * .6));
    }
    return out;
  }

  static Float64List _schroeder(Float64List input) {
    const combs = [0.0297, 0.0371, 0.0411, 0.0437];
    const rt60 = .7;
    final out = Float64List(input.length);
    for (final d in combs) {
      final n = (d * rate).round();
      final g = math.pow(10, -3 * d / rt60).toDouble();
      final buf = Float64List(n);
      var idx = 0, damp = 0.0;
      for (var i = 0; i < input.length; i++) {
        final y = buf[idx];
        damp = y * .55 + damp * .45; // escurece a cauda, como o eco da prévia
        buf[idx] = input[i] + damp * g;
        idx = (idx + 1) % n;
        out[i] += y * .25;
      }
    }
    for (final (d, g) in const [(0.005, .7), (0.0017, .7)]) {
      final n = (d * rate).round();
      final buf = Float64List(n);
      var idx = 0;
      for (var i = 0; i < out.length; i++) {
        final b = buf[idx];
        final y = -g * out[i] + b;
        buf[idx] = out[i] + g * y;
        idx = (idx + 1) % n;
        out[i] = y;
      }
    }
    // Sem eco nos primeiros 10 ms (como a resposta ao impulso da prévia).
    final pre = (0.01 * rate).round();
    final shifted = Float64List(out.length);
    for (var i = pre; i < out.length; i++) {
      shifted[i] = out[i - pre];
    }
    return shifted;
  }
}

class _Biquad {
  _Biquad(this.type, this.q);
  final String type;
  final double q;
  double _b0 = 1, _b1 = 0, _b2 = 0, _a1 = 0, _a2 = 0, _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;
  double _f = -1;

  void set(double freq) {
    if ((freq - _f).abs() < .5) return;
    _f = freq;
    final w = 2 * math.pi * math.min(freq, Synth.rate * .45) / Synth.rate;
    final alpha = math.sin(w) / (2 * q), c = math.cos(w);
    double b0, b1, b2;
    final a0 = 1 + alpha;
    switch (type) {
      case 'highpass':
        b0 = (1 + c) / 2;
        b1 = -(1 + c);
        b2 = (1 + c) / 2;
      case 'bandpass':
        b0 = alpha;
        b1 = 0;
        b2 = -alpha;
      default:
        b0 = (1 - c) / 2;
        b1 = 1 - c;
        b2 = (1 - c) / 2;
    }
    _b0 = b0 / a0;
    _b1 = b1 / a0;
    _b2 = b2 / a0;
    _a1 = -2 * c / a0;
    _a2 = (1 - alpha) / a0;
  }

  double process(double x) {
    final y = _b0 * x + _b1 * _x1 + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}

/// Compressor leve (−22 dB, 3:1, 5 ms, 250 ms), como o da prévia.
class _Compressor {
  double _env = 0;
  static final _attack = math.exp(-1 / (.005 * Synth.rate));
  static final _release = math.exp(-1 / (.25 * Synth.rate));
  static final _threshold = math.pow(10, -22 / 20).toDouble();

  double process(double x) {
    final a = x.abs();
    _env = a > _env ? _attack * _env + (1 - _attack) * a : _release * _env + (1 - _release) * a;
    if (_env <= _threshold) return x;
    final over = _env / _threshold;
    final gain = math.pow(over, 1 / 3 - 1).toDouble();
    return x * gain;
  }
}

/// WAV mono 16 bits; corta o silêncio do fim (abaixo de −60 dB) e devolve a duração em ms.
int writeWav(File file, Float64List samples, double gain) {
  var last = samples.length - 1;
  const floor = 0.001;
  while (last > 0 && (samples[last] * gain).abs() < floor) {
    last--;
  }
  final n = last + 1 + (Synth.rate * .02).round(); // 20 ms de folga
  final count = math.min(n, samples.length);
  final data = ByteData(44 + count * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + count * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, Synth.rate, Endian.little);
  data.setUint32(28, Synth.rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, count * 2, Endian.little);
  for (var i = 0; i < count; i++) {
    final v = (samples[i] * gain).clamp(-1.0, 1.0);
    data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  file.writeAsBytesSync(data.buffer.asUint8List());
  return (count * 1000 / Synth.rate).round();
}
