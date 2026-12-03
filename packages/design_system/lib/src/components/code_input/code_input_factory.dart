import 'package:flutter/widgets.dart';

import 'code_input_view_model.dart';

abstract final class CodeInputFactory {
  static CodeInputViewModel sixDigits({required ValueChanged<String> onChanged, String? errorText, bool autofocus = false}) =>
      CodeInputViewModel(onChanged: onChanged, errorText: errorText, autofocus: autofocus);
}
