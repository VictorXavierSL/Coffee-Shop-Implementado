import 'package:flutter/material.dart';

import 'status_card_view_model.dart';

abstract final class StatusCardFactory {
  static StatusCardViewModel orderStatus({required String title, required String message}) {
    return StatusCardViewModel(icon: Icons.delivery_dining_rounded, title: title, message: message);
  }

  static StatusCardViewModel courier({
    required String name,
    required String role,
  }) {
    return StatusCardViewModel(
      icon: Icons.person_rounded,
      title: name,
      message: role,
      isBordered: false,
    );
  }
}
