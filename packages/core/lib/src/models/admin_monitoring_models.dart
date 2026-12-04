import 'package:flutter/foundation.dart';

import 'models.dart';

/// Período do dashboard (027 FR-001), no fuso de Palmas-TO.
enum DashboardPeriodKind {
  today('today', 'Hoje'),
  week('7d', '7 dias'),
  month('30d', '30 dias'),
  custom('custom', 'Intervalo');

  const DashboardPeriodKind(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DashboardPeriodKind fromApi(String v) => values.firstWhere((p) => p.apiValue == v, orElse: () => today);
}

/// Período pedido ao servidor: um dos fixos, ou um intervalo de datas de Palmas (inclusivo).
@immutable
class DashboardPeriod {
  const DashboardPeriod(this.kind, {this.from, this.to});
  const DashboardPeriod.today() : this(DashboardPeriodKind.today);

  final DashboardPeriodKind kind;
  final DateTime? from;
  final DateTime? to;

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, String> get query => {
        'period': kind.apiValue,
        if (kind == DashboardPeriodKind.custom && from != null) 'from': _date(from!),
        if (kind == DashboardPeriodKind.custom && to != null) 'to': _date(to!),
      };

  @override
  bool operator ==(Object other) => other is DashboardPeriod && other.kind == kind && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(kind, from, to);
}

/// Um ponto do gráfico: por hora no "Hoje", por dia nos outros.
@immutable
class DashboardPoint {
  const DashboardPoint({required this.at, required this.revenue, required this.profit});
  final DateTime at;
  final double revenue;
  final double profit;

  factory DashboardPoint.fromJson(Json json) => DashboardPoint(
        at: DateTime.parse(json['at'] as String),
        revenue: (json['revenue'] as num).toDouble(),
        profit: (json['profit'] as num).toDouble(),
      );
}

/// Resumo do período (027 FR-002), calculado pelo servidor.
@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.period,
    required this.hourly,
    required this.revenue,
    required this.discounts,
    required this.refunds,
    required this.retainedFees,
    required this.cost,
    required this.profit,
    required this.orders,
    required this.averageTicket,
    required this.missingCostProducts,
    required this.series,
  });

  final DashboardPeriodKind period;

  /// Série por hora ("Hoje") ou por dia.
  final bool hourly;
  final double revenue;
  final double discounts;
  final double refunds;
  final double retainedFees;
  final double cost;
  final double profit;
  final int orders;
  final double averageTicket;
  final int missingCostProducts;
  final List<DashboardPoint> series;

  factory DashboardSummary.fromJson(Json json) {
    double n(String k) => ((json[k] as num?) ?? 0).toDouble();
    return DashboardSummary(
      period: DashboardPeriodKind.fromApi(json['period'] as String? ?? 'today'),
      hourly: json['granularity'] == 'hour',
      revenue: n('revenue'),
      discounts: n('discounts'),
      refunds: n('refunds'),
      retainedFees: n('retainedFees'),
      cost: n('cost'),
      profit: n('profit'),
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      averageTicket: n('averageTicket'),
      missingCostProducts: (json['missingCostProducts'] as num?)?.toInt() ?? 0,
      series: [for (final p in (json['series'] as List? ?? const [])) DashboardPoint.fromJson(p as Json)],
    );
  }
}

/// Café no ranking de mais pedidos.
@immutable
class MostOrderedEntry {
  const MostOrderedEntry({required this.productId, required this.name, required this.units, required this.revenue});
  final String productId;
  final String name;
  final int units;
  final double revenue;

  factory MostOrderedEntry.fromJson(Json json) => MostOrderedEntry(
        productId: json['productId'] as String,
        name: json['name'] as String,
        units: (json['units'] as num).toInt(),
        revenue: (json['revenue'] as num).toDouble(),
      );
}

/// Café no ranking de mais bem avaliados (mínimo 3 avaliações visíveis).
@immutable
class BestRatedEntry {
  const BestRatedEntry({required this.productId, required this.name, required this.average, required this.count});
  final String productId;
  final String name;
  final double average;
  final int count;

  factory BestRatedEntry.fromJson(Json json) => BestRatedEntry(
        productId: json['productId'] as String,
        name: json['name'] as String,
        average: (json['average'] as num).toDouble(),
        count: (json['count'] as num).toInt(),
      );
}

@immutable
class DashboardRankings {
  const DashboardRankings({required this.mostOrdered, required this.bestRated});
  final List<MostOrderedEntry> mostOrdered;
  final List<BestRatedEntry> bestRated;

  factory DashboardRankings.fromJson(Json json) => DashboardRankings(
        mostOrdered: [for (final e in (json['mostOrdered'] as List? ?? const [])) MostOrderedEntry.fromJson(e as Json)],
        bestRated: [for (final e in (json['bestRated'] as List? ?? const [])) BestRatedEntry.fromJson(e as Json)],
      );
}

/// Um bairro (ou "Outros") com as contagens. [lat]/[lng] = centro do bairro, nunca um endereço.
@immutable
class DistrictStats {
  const DistrictStats({
    required this.name,
    required this.orders,
    required this.customers,
    required this.revenue,
    this.lat,
    this.lng,
  });
  final String name;
  final int orders;
  final int customers;
  final double revenue;
  final double? lat;
  final double? lng;

  bool get hasCenter => lat != null && lng != null;

  factory DistrictStats.fromJson(Json json) {
    final center = json['center'] as Json?;
    return DistrictStats(
      name: json['name'] as String,
      orders: (json['orders'] as num).toInt(),
      customers: (json['customers'] as num).toInt(),
      revenue: (json['revenue'] as num).toDouble(),
      lat: (center?['lat'] as num?)?.toDouble(),
      lng: (center?['lng'] as num?)?.toDouble(),
    );
  }
}

@immutable
class DashboardRegions {
  const DashboardRegions({required this.districts, required this.pickUp, this.tileUrl, this.attribution});
  final List<DistrictStats> districts;

  /// Imagens do mapa (008); `null` = só a lista e o mapa simplificado.
  final String? tileUrl;
  final String? attribution;

  /// "Retirada na loja", numa linha à parte.
  final DistrictStats pickUp;

  factory DashboardRegions.fromJson(Json json) {
    final p = (json['pickUp'] as Json?) ?? const {};
    return DashboardRegions(
      districts: [for (final d in (json['districts'] as List? ?? const [])) DistrictStats.fromJson(d as Json)],
      pickUp: DistrictStats(
        name: 'Retirada na loja',
        orders: (p['orders'] as num?)?.toInt() ?? 0,
        customers: (p['customers'] as num?)?.toInt() ?? 0,
        revenue: ((p['revenue'] as num?) ?? 0).toDouble(),
      ),
      tileUrl: json['tileUrl'] as String?,
      attribution: json['attribution'] as String?,
    );
  }
}

/// Situação de um serviço: verde (ok), amarelo (lento ou plano B) ou vermelho (fora).
enum ServiceState {
  ok('ok'),
  slow('slow'),
  fallback('fallback'),
  down('down');

  const ServiceState(this.apiValue);
  final String apiValue;

  static ServiceState fromApi(String v) => values.firstWhere((s) => s.apiValue == v, orElse: () => down);
}

@immutable
class ServiceHealth {
  const ServiceHealth({
    required this.id,
    required this.label,
    required this.state,
    required this.simulated,
    required this.checkedAt,
    this.latencyMs,
    this.history = const {},
  });
  final String id;
  final String label;
  final ServiceState state;
  final bool simulated;
  final DateTime checkedAt;
  final int? latencyMs;

  /// Verificações das últimas 24 h por estado.
  final Map<ServiceState, int> history;

  factory ServiceHealth.fromJson(Json json) {
    final h = (json['history24h'] as Json?) ?? const {};
    return ServiceHealth(
      id: json['id'] as String,
      label: json['label'] as String,
      state: ServiceState.fromApi(json['state'] as String),
      simulated: json['simulated'] == true,
      checkedAt: DateTime.parse(json['checkedAt'] as String),
      latencyMs: (json['latencyMs'] as num?)?.toInt(),
      history: {for (final s in ServiceState.values) s: (h[s.apiValue] as num?)?.toInt() ?? 0},
    );
  }
}

@immutable
class ErrorCount {
  const ErrorCount(this.code, this.count);
  final String code;
  final int count;
}

/// Status do servidor (027 US3).
@immutable
class ServerStatus {
  const ServerStatus({
    required this.services,
    required this.averageResponseMs,
    required this.ordersPerMinute,
    required this.upSince,
    required this.serverVersion,
    required this.contractVersion,
    required this.reviewQueue,
    required this.errors24h,
  });
  final List<ServiceHealth> services;
  final int averageResponseMs;
  final double ordersPerMinute;
  final DateTime upSince;
  final String serverVersion;
  final String contractVersion;
  final int reviewQueue;
  final List<ErrorCount> errors24h;

  factory ServerStatus.fromJson(Json json) => ServerStatus(
        services: [for (final s in (json['services'] as List? ?? const [])) ServiceHealth.fromJson(s as Json)],
        averageResponseMs: (json['averageResponseMs'] as num?)?.toInt() ?? 0,
        ordersPerMinute: ((json['ordersPerMinute'] as num?) ?? 0).toDouble(),
        upSince: DateTime.parse(json['upSince'] as String),
        serverVersion: json['serverVersion'] as String? ?? '',
        contractVersion: json['contractVersion'] as String? ?? '',
        reviewQueue: (json['reviewQueue'] as num?)?.toInt() ?? 0,
        errors24h: [
          for (final e in (json['errors24h'] as List? ?? const []))
            ErrorCount((e as Json)['code'] as String, (e['count'] as num).toInt()),
        ],
      );
}
