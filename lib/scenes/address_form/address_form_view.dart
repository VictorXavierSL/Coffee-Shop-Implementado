import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'address_form_view_model.dart';

class AddressFormView extends StatefulWidget {
  const AddressFormView({super.key, required this.viewModel});
  final AddressFormViewModel viewModel;

  @override
  State<AddressFormView> createState() => _AddressFormViewState();
}

class _AddressFormViewState extends State<AddressFormView> {
  AddressFormViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget gap() => const SizedBox(height: AppSpacing.md);
    return InterScreenHost(
      controller: vm,
      child: PopScope(
        canPop: !vm.firstAccess,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: vm,
              builder: (context, _) => vm.onMapStep
                  ? _MapStep(vm: vm)
                  : Column(
                      children: [
                        if (!vm.firstAccess)
                          TopBarComponent(viewModel: TopBarFactory.back(title: 'Endereço', onBack: vm.close)),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            children: [
                              if (vm.firstAccess) ...[
                                const SizedBox(height: AppSpacing.lg),
                                Text('Onde entregamos?',
                                    style: AppTypography.display.copyWith(color: c.textPrimary, height: 1.2)),
                                const SizedBox(height: AppSpacing.xs),
                                Text('Cadastre seu endereço em Palmas - TO para pedir seu café.',
                                    style: AppTypography.body.copyWith(color: c.textSecondary)),
                                const SizedBox(height: AppSpacing.lg),
                              ],
                              AppTextFieldComponent(viewModel: vm.cepField),
                              if (vm.isLookingUp)
                                Padding(
                                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                                  child: Row(children: [
                                    SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: c.primary)),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text('Buscando o CEP…',
                                        style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                  ]),
                                ),
                              if (vm.cepNote != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                                  child:
                                      Text(vm.cepNote!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                ),
                              gap(),
                              AppTextFieldComponent(
                                  key: ValueKey('street${vm.fillGeneration}${vm.cepOk}'), viewModel: vm.streetField),
                              gap(),
                              AppTextFieldComponent(
                                  key: ValueKey('district${vm.fillGeneration}${vm.cepOk}'),
                                  viewModel: vm.districtField),
                              gap(),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                      flex: 3,
                                      child: AppTextFieldComponent(
                                          key: ValueKey('block${vm.cepOk}'), viewModel: vm.blockField)),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                      flex: 2,
                                      child: AppTextFieldComponent(
                                          key: ValueKey('lot${vm.cepOk}'), viewModel: vm.lotField)),
                                ],
                              ),
                              gap(),
                              AppTextFieldComponent(
                                  key: ValueKey('complement${vm.cepOk}'), viewModel: vm.complementField),
                              gap(),
                              AppTextFieldComponent(
                                  key: ValueKey('reference${vm.cepOk}'), viewModel: vm.referenceField),
                              const SizedBox(height: AppSpacing.xs),
                              Text('Palmas - TO', style: AppTypography.captionStrong.copyWith(color: c.textSecondary)),
                              if (vm.formError != null) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(vm.formError!, style: AppTypography.caption.copyWith(color: c.danger)),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                              ActionButtonComponent(viewModel: vm.saveButton),
                              if (vm.firstAccess) ...[
                                const SizedBox(height: AppSpacing.xs),
                                TextButton(
                                  onPressed: vm.logout,
                                  child: Text('Sair da conta',
                                      style: AppTypography.titleSmall.copyWith(color: c.textSecondary)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Passo do mapa (014-B): o mapa corre sob o pino fixo no centro; ao parar, a prévia do trajeto
/// e da taxa. Sem imagens, o mapa simplificado e "Salvar endereço" (ponto pendente).
class _MapStep extends StatelessWidget {
  const _MapStep({required this.vm});
  final AddressFormViewModel vm;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final location = vm.location;
    final pin = vm.pin;
    final summary = vm.mapSummary;
    return Column(
      children: [
        TopBarComponent(viewModel: TopBarFactory.back(title: 'Confirme no mapa', onBack: vm.backToForm)),
        Expanded(
          child: vm.mapDown || location == null || pin == null
              ? SimpleMapComponent(viewModel: vm.simpleMap)
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(pin.lat, pin.lng),
                        initialZoom: 17,
                        onMapEvent: (event) {
                          if (event is MapEventMoveEnd || event is MapEventFlingAnimationEnd) {
                            final p = event.camera.center;
                            vm.onPinMoved(MapPoint(p.latitude, p.longitude));
                          }
                        },
                      ),
                      children: [
                        TileLayer(urlTemplate: location.tileUrl, userAgentPackageName: 'dev.coffeeshop.demo'),
                        if ((vm.routePreview?.route.points.length ?? 0) >= 2)
                          PolylineLayer(polylines: [
                            Polyline(
                              points: [for (final p in vm.routePreview!.route.points) LatLng(p.lat, p.lng)],
                              strokeWidth: 4,
                              color: c.primary,
                            ),
                          ]),
                        RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution(location.attribution ?? '© colaboradores do OpenStreetMap')
                          ],
                        ),
                      ],
                    ),
                    IgnorePointer(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 36),
                        child: Icon(Icons.location_on_rounded,
                            size: 44, color: c.primary, semanticLabel: 'Pino do endereço'),
                      ),
                    ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                vm.mapDown
                    ? 'O mapa não respondeu. Você pode confirmar o ponto depois, pelo pedido.'
                    : location?.found == true
                        ? 'Confira se o pino está na sua casa.'
                        : 'Não achamos o endereço exato. Arraste o mapa até a sua casa.',
                style: AppTypography.caption.copyWith(color: c.textSecondary),
              ),
              if (summary != null) ...[
                const SizedBox(height: AppSpacing.sm),
                MapSummaryComponent(viewModel: summary),
              ],
              if (vm.mapError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(vm.mapError!, style: AppTypography.caption.copyWith(color: c.danger)),
              ],
              const SizedBox(height: AppSpacing.md),
              ActionButtonComponent(viewModel: vm.confirmButton),
            ],
          ),
        ),
      ],
    );
  }
}
