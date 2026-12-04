import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_regions_view_model.dart';

class AdminRegionsView extends StatefulWidget {
  const AdminRegionsView({super.key, required this.viewModel});
  final AdminRegionsViewModel viewModel;

  @override
  State<AdminRegionsView> createState() => _AdminRegionsViewState();
}

class _AdminRegionsViewState extends State<AdminRegionsView> {
  AdminRegionsViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final c = context.colors;
            final list = vm.districtList;
            final pickUp = vm.pickUpLine;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  if (list != null) RankingListComponent(viewModel: list),
                  if (pickUp != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(pickUp, style: AppTypography.body.copyWith(color: c.textBody)),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (vm.canShowMap)
                    ActionButtonComponent(viewModel: vm.mapButton)
                  else if (list != null && list.entries.isNotEmpty)
                    Text(AdminRegionsViewModel.mapUnavailable, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  if (vm.showMap) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(height: 280, child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.lg), child: _map(context))),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Um círculo por bairro, no centro do bairro. Mais escuro = mais pedidos.',
                        style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  ],
                ],
              ),
            );
          },
        ),
      );

  Widget _map(BuildContext context) {
    final c = context.colors;
    final circles = vm.circles;
    final tiles = vm.tileUrl;
    if (tiles == null) return _SimpleRegionsMap(circles: circles);
    final points = [for (final x in circles) LatLng(x.lat, x.lng)];
    return Semantics(
      label: circles.map((x) => x.label).join('; '),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: points.first,
          initialZoom: 12,
          initialCameraFit: points.length < 2
              ? null
              : CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(48)),
        ),
        children: [
          TileLayer(urlTemplate: tiles, userAgentPackageName: 'dev.coffeeshop.demo'),
          CircleLayer(circles: [
            for (final x in circles)
              CircleMarker(
                point: LatLng(x.lat, x.lng),
                radius: 22,
                color: c.primary.withValues(alpha: x.intensity),
                borderColor: c.coffeeDeep,
                borderStrokeWidth: 1,
              ),
          ]),
          RichAttributionWidget(attributions: [TextSourceAttribution(vm.attribution)]),
        ],
      ),
    );
  }
}

/// Mapa simplificado (sem imagens): os círculos na posição relativa dos centros dos bairros.
class _SimpleRegionsMap extends StatelessWidget {
  const _SimpleRegionsMap({required this.circles});
  final List<RegionCircle> circles;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: circles.map((x) => x.label).join('; '),
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, box) {
        const pad = 40.0;
        final lats = circles.map((x) => x.lat), lngs = circles.map((x) => x.lng);
        final minLat = lats.reduce((a, b) => a < b ? a : b), maxLat = lats.reduce((a, b) => a > b ? a : b);
        final minLng = lngs.reduce((a, b) => a < b ? a : b), maxLng = lngs.reduce((a, b) => a > b ? a : b);
        double fx(double lng) => maxLng == minLng ? box.maxWidth / 2 : pad + (lng - minLng) / (maxLng - minLng) * (box.maxWidth - pad * 2);
        double fy(double lat) => maxLat == minLat ? box.maxHeight / 2 : pad + (maxLat - lat) / (maxLat - minLat) * (box.maxHeight - pad * 2);
        return Container(
          color: c.surfaceVariant,
          child: Stack(children: [
            for (final x in circles)
              Positioned(
                left: fx(x.lng) - 22,
                top: fy(x.lat) - 22,
                child: Column(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.primary.withValues(alpha: x.intensity),
                      shape: BoxShape.circle,
                      border: Border.all(color: c.coffeeDeep),
                    ),
                  ),
                  Text(x.name, style: AppTypography.caption.copyWith(color: c.textPrimary)),
                ]),
              ),
            Positioned(
              right: AppSpacing.xs,
              bottom: AppSpacing.xs,
              child: Text('Mapa simplificado', style: AppTypography.caption.copyWith(color: c.textSecondary)),
            ),
          ]),
        );
      }),
    );
  }
}
