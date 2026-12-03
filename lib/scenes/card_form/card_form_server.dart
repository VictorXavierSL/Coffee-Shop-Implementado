import 'package:core/core.dart';

abstract interface class CardFormServer {
  /// `POST /me/cards` (011-A): devolve só o mascarado.
  Future<SavedCard> create(CardDraft draft);
}

class DefaultCardFormServer implements CardFormServer {
  DefaultCardFormServer({required CardRepository cardRepository}) : _cards = cardRepository;

  final CardRepository _cards;

  @override
  Future<SavedCard> create(CardDraft draft) => _cards.create(draft);
}
