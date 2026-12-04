import 'progress_steps_view_model.dart';

abstract final class ProgressStepsFactory {
  /// [labels] na ordem; [current] = índice da etapa atual (igual ao tamanho = todas cheias).
  static ProgressStepsViewModel make({required List<String> labels, required int current}) => ProgressStepsViewModel(
        steps: [
          for (var i = 0; i < labels.length; i++)
            ProgressStep(
              labels[i],
              i < current ? ProgressStepState.full : (i == current ? ProgressStepState.current : ProgressStepState.empty),
            ),
        ],
      );
}
