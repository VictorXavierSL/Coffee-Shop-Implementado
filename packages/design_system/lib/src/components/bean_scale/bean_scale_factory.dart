import 'bean_scale_view_model.dart';

abstract final class BeanScaleFactory {
  /// Índice sensorial; o valor é preso entre 0 e 5 e arredondado ao meio grão.
  static BeanScaleViewModel index({required String label, required double value}) =>
      BeanScaleViewModel(label: label, value: ((value.clamp(0, 5)) * 2).round() / 2);
}
