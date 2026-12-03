import 'package:shelf/shelf.dart';

/// Atraso artificial (`SERVER_DEBUG_DELAY_MS`), só com `DEMO_MODE=true`: serve para ver o
/// loading da 004. Com atraso zero, não faz nada.
Middleware debugDelay(Duration delay, {required bool demoMode}) => (inner) {
      if (!demoMode || delay <= Duration.zero) return inner;
      return (request) async {
        if (request.method != 'OPTIONS') await Future<void>.delayed(delay);
        return inner(request);
      };
    };
