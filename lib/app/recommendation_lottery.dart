import 'dart:math';

/// Sorteio do popup da indicação do dia (006 R7): a chance vem do servidor e o app sorteia com
/// um [Random] injetável. Sorteia **uma vez por abertura do app** ([drawn] fica em memória e só
/// zera quando o app reinicia; voltar à Home não sorteia de novo).
class RecommendationLottery {
  RecommendationLottery({Random? random}) : random = random ?? Random();

  Random random;
  bool drawn = false;

  /// `true` quando a Home ainda pode pedir a indicação nesta abertura (e marca o pedido).
  bool claim() {
    if (drawn) return false;
    drawn = true;
    return true;
  }

  /// Mostra o popup se o número sorteado ficar abaixo de [chance] (0 a 1).
  bool wins(double chance) => random.nextDouble() < chance;
}
