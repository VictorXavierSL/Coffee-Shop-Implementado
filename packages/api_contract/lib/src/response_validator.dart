import 'contract.dart';

/// Confere uma resposta real contra o contrato.
///
/// Cada divergência sai no formato `ROTA · campo · esperado X, veio Y`, por exemplo
/// `POST /orders/quote · deliveryFee · esperado number, veio string`.
class ResponseValidator {
  ResponseValidator(this.contract);

  final ContractDocument contract;

  static final _dateTime =
      RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,9})?Z$');

  /// Valida status e corpo da resposta de `method path`. Lista vazia = conforme.
  List<String> validate({
    required String method,
    required String path,
    required int status,
    Object? body,
  }) {
    final op = contract.find(method, path);
    final route = '${method.toUpperCase()} ${path.split('?').first}';
    if (op == null) return ['$route · (rota) · esperado rota do contrato, veio rota inexistente'];
    if (!op.expectsStatus(status)) {
      final expected = op.responses.keys.join('|');
      return ['${op.label} · (status) · esperado $expected, veio $status'];
    }
    final schema = op.responseSchema(status);
    final problems = <String>[];
    if (schema == null) {
      if (body != null) {
        problems.add('${op.label} · (corpo) · esperado sem corpo, veio ${_typeOf(body)}');
      }
      return problems;
    }
    _check(schema, body, '', op.label, problems);
    return problems;
  }

  /// Valida um valor contra um schema solto (usado nos testes do próprio validador).
  List<String> validateValue(Map<String, Object?> schema, Object? value, {String label = 'valor'}) {
    final problems = <String>[];
    _check(schema, value, '', label, problems);
    return problems;
  }

  void _check(Map<String, Object?> schema, Object? value, String field, String label,
      List<String> out) {
    String where() => field.isEmpty ? '(corpo)' : field;
    void fail(String expected, String got) => out.add('$label · ${where()} · esperado $expected, veio $got');

    if (value == null) {
      if (schema['nullable'] == true) return;
      fail(_describe(schema), 'null');
      return;
    }

    final allOf = schema['allOf'] as List<Object?>?;
    if (allOf != null) {
      for (final part in allOf) {
        _check(part as Map<String, Object?>, value, field, label, out);
      }
    }

    final type = schema['type'] as String?;
    switch (type) {
      case 'object':
        if (value is! Map) return fail('object', _typeOf(value));
        final required = (schema['required'] as List<Object?>?) ?? const [];
        for (final name in required) {
          if (!value.containsKey(name)) {
            out.add('$label · ${_join(field, '$name')} · esperado campo obrigatório, veio ausente');
          }
        }
        final props = (schema['properties'] as Map<String, Object?>?) ?? const {};
        for (final p in props.entries) {
          if (value.containsKey(p.key)) {
            _check(p.value as Map<String, Object?>, value[p.key], _join(field, p.key), label, out);
          }
        }
        // Campos a mais são aceitos (compatibilidade: o cliente ignora campos novos).
        return;
      case 'array':
        if (value is! List) return fail('array', _typeOf(value));
        final min = schema['minItems'] as int?;
        final max = schema['maxItems'] as int?;
        if (min != null && value.length < min) fail('ao menos $min itens', '${value.length}');
        if (max != null && value.length > max) fail('no máximo $max itens', '${value.length}');
        final items = schema['items'] as Map<String, Object?>?;
        if (items != null && items.isNotEmpty) {
          for (var i = 0; i < value.length; i++) {
            _check(items, value[i], '$field[$i]', label, out);
          }
        }
        return;
      case 'string':
        if (value is! String) return fail('string', _typeOf(value));
        _checkEnum(schema, value, fail);
        final minL = schema['minLength'] as int?;
        final maxL = schema['maxLength'] as int?;
        if (minL != null && value.length < minL) fail('ao menos $minL caracteres', '${value.length}');
        if (maxL != null && value.length > maxL) fail('no máximo $maxL caracteres', '${value.length}');
        final pattern = schema['pattern'] as String?;
        if (pattern != null && !RegExp(pattern).hasMatch(value)) fail('padrão $pattern', '"$value"');
        if (schema['format'] == 'date-time' && !_dateTime.hasMatch(value)) {
          fail('date-time em UTC com Z', '"$value"');
        }
        return;
      case 'integer':
        if (value is! int) return fail('integer', _typeOf(value));
        _checkRange(schema, value, fail);
        _checkEnum(schema, value, fail);
        return;
      case 'number':
        if (value is! num) return fail('number', _typeOf(value));
        _checkRange(schema, value, fail);
        final multiple = schema['multipleOf'] as num?;
        if (multiple != null) {
          final ratio = value / multiple;
          if ((ratio - ratio.roundToDouble()).abs() > 1e-6) fail('múltiplo de $multiple', '$value');
        }
        return;
      case 'boolean':
        if (value is! bool) return fail('boolean', _typeOf(value));
        return;
      case null:
        _checkEnum(schema, value, fail);
        return;
    }
  }

  void _checkRange(Map<String, Object?> schema, num value, void Function(String, String) fail) {
    final min = schema['minimum'] as num?;
    final max = schema['maximum'] as num?;
    if (min != null && value < min) fail('≥ $min', '$value');
    if (max != null && value > max) fail('≤ $max', '$value');
  }

  void _checkEnum(Map<String, Object?> schema, Object value, void Function(String, String) fail) {
    final values = schema['enum'] as List<Object?>?;
    if (values != null && !values.contains(value)) fail('um de ${values.join('|')}', '"$value"');
  }

  static String _join(String parent, String name) => parent.isEmpty ? name : '$parent.$name';

  static String _describe(Map<String, Object?> schema) {
    final type = schema['type'];
    if (type != null) return '$type';
    if (schema['allOf'] != null) return 'object';
    return 'valor';
  }

  static String _typeOf(Object? value) => switch (value) {
        null => 'null',
        String() => 'string',
        bool() => 'boolean',
        int() => 'integer',
        num() => 'number',
        List() => 'array',
        Map() => 'object',
        _ => value.runtimeType.toString(),
      };
}
