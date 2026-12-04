import 'package:flutter/widgets.dart';

import 'rating_form_view_model.dart';

abstract final class RatingFormFactory {
  static RatingFormViewModel make({
    required String title,
    String? subtitle,
    int rating = 0,
    String comment = '',
    int? commentCount,
    int maxLength = 250,
    String submitLabel = 'Enviar avaliação',
    String? errorText,
    bool isSaving = false,
    ValueChanged<int>? onRatingChanged,
    ValueChanged<String>? onCommentChanged,
    VoidCallback? onSubmit,
  }) =>
      RatingFormViewModel(
        title: title,
        subtitle: subtitle,
        rating: rating.clamp(0, 5),
        comment: comment,
        // Sem a contagem da cena, conta como o cliente vê (graphemes).
        commentCount: commentCount ?? comment.characters.length,
        maxLength: maxLength,
        submitLabel: submitLabel,
        errorText: errorText,
        isSaving: isSaving,
        onRatingChanged: onRatingChanged,
        onCommentChanged: onCommentChanged,
        onSubmit: onSubmit,
      );
}
