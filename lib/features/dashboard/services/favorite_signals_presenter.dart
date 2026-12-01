import 'package:can_core/can_core.dart';

import '../models/favorite_signal_key.dart';
import '../models/favorites_filter_mode.dart';
import '../state/favorites_controller.dart';

class FavoriteSignalsPresenter {
  static List<SignalDisplayData> prepare({
    required List<SignalDisplayData> signals,
    required FavoritesController controller,
    required String gatewayHost,
    required int gatewayPort,
    required String canPort,
    required FavoritesFilterMode filter,
  }) {
    final favorites = <SignalDisplayData>[];
    final others = <SignalDisplayData>[];

    for (final signal in signals) {
      final key = FavoriteSignalKey(
        gatewayHost: gatewayHost,
        gatewayPort: gatewayPort,
        canPort: canPort,
        signalTag: signal.tag,
      );

      final isFavorite = controller.isFavorite(key);

      final displaySignal = signal.copyWith(isFavorite: isFavorite);

      if (isFavorite) {
        favorites.add(displaySignal);
      } else {
        others.add(displaySignal);
      }
    }

    if (filter == FavoritesFilterMode.favorites) {
      return favorites;
    }

    return [...favorites, ...others];
  }
}
