import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'order_tracking_view_model.dart';

class OrderTrackingView extends StatefulWidget {
  const OrderTrackingView({super.key, required this.viewModel});

  final OrderTrackingViewModel viewModel;

  @override
  State<OrderTrackingView> createState() => _OrderTrackingViewState();
}

class _OrderTrackingViewState extends State<OrderTrackingView> {
  OrderTrackingViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
    vm.startPolling();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final state = vm.contentState;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: state != null
                ? StateViewComponent(viewModel: state)
                : vm.order == null
                    ? const SizedBox.shrink()
                    : ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.32,
                            child: _DeliveryMapView(viewModel: vm),
                          ),
                          _TrackingSheet(viewModel: vm),
                        ],
                      ),
          );
        },
      ),
    );
  }
}

class _TrackingSheet extends StatelessWidget {
  const _TrackingSheet({required this.viewModel});

  final OrderTrackingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final courier = viewModel.courierCard;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        boxShadow: AppShadows.bottomBar,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 45,
                height: 5,
                decoration: BoxDecoration(
                    color: c.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill)),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(viewModel.headline,
                  style: AppTypography.title.copyWith(color: c.textPrimary)),
              const SizedBox(height: AppSpacing.xxs),
              Text(viewModel.destination,
                  style:
                      AppTypography.caption.copyWith(color: c.textSecondary)),
              const SizedBox(height: AppSpacing.md),
              StepProgressComponent(viewModel: viewModel.progress),
              if (viewModel.mapSummary != null) ...[
                const SizedBox(height: AppSpacing.md),
                MapSummaryComponent(viewModel: viewModel.mapSummary!),
              ],
              const SizedBox(height: AppSpacing.md),
              StatusCardComponent(viewModel: viewModel.statusCard),
              if (courier != null) ...[
                const SizedBox(height: AppSpacing.md),
                StatusCardComponent(viewModel: courier),
              ],
              if (viewModel.mainButton case final button?) ...[
                const SizedBox(height: AppSpacing.lg),
                ActionButtonComponent(viewModel: button),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
/// Mapa da entrega (008): o real (OpenStreetMap) com o trajeto, ou o simplificado do DS.
class _DeliveryMapView extends StatefulWidget {
  const _DeliveryMapView({required this.viewModel});

  final OrderTrackingViewModel viewModel;

  @override
  State<_DeliveryMapView> createState() => _DeliveryMapViewState();
}

class _DeliveryMapViewState extends State<_DeliveryMapView> {
  Timer? _tilesTimer;
  bool _anyTile = false;

  OrderTrackingViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    _tilesTimer?.cancel();
    super.dispose();
  }

  void _armTilesTimer() {
    if (_anyTile || _tilesTimer != null) return;
    _tilesTimer = Timer(OrderTrackingViewModel.tilesTimeout, () {
      if (!_anyTile) vm.onTilesTimeout();
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = vm.deliveryMap;
    if (vm.useSimpleMap || m == null) {
      _tilesTimer?.cancel();
      _tilesTimer = null;
      return SimpleMapComponent(viewModel: vm.simpleMap);
    }
    _armTilesTimer();
    final c = context.colors;
    LatLng ll(MapPoint p) => LatLng(p.lat, p.lng);
    final points = [
      ll(m.store),
      if (m.destination != null) ll(m.destination!),
      for (final p in vm.routePoints) ll(p),
    ];
    final courier = m.courierPosition;
    return FlutterMap(
      options: MapOptions(
        initialCenter: ll(m.store),
        initialZoom: 15,
        initialCameraFit: points.length < 2
            ? null
            : CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(40)),
      ),
      children: [
        TileLayer(
          urlTemplate: m.tileUrl,
          userAgentPackageName: 'dev.coffeeshop.demo',
          tileBuilder: (context, tile, image) {
            if (image.readyToDisplay && !_anyTile) _anyTile = true;
            return tile;
          },
        ),
        if (vm.routePoints.length >= 2)
          PolylineLayer(polylines: [
            Polyline(points: [for (final p in vm.routePoints) ll(p)], strokeWidth: 5, color: c.primary),
          ]),
        MarkerLayer(markers: [
          Marker(
            point: ll(m.store),
            width: 40,
            height: 40,
            child: Icon(Icons.storefront_rounded, color: c.coffeeDeep, size: 32),
          ),
          if (m.destination != null)
            Marker(
              point: ll(m.destination!),
              width: 40,
              height: 40,
              child: Icon(Icons.location_on_rounded, color: c.success, size: 36),
            ),
          if (courier != null)
            Marker(
              point: ll(courier),
              width: 40,
              height: 40,
              child: Icon(Icons.delivery_dining_rounded, color: c.primary, size: 32),
            ),
        ]),
        RichAttributionWidget(
          attributions: [TextSourceAttribution(m.attribution ?? '© colaboradores do OpenStreetMap')],
        ),
      ],
    );
  }
}
