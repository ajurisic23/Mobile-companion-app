import 'package:flutter/foundation.dart';

import '../models/favorite_signal_key.dart';

class FavoritesController extends ChangeNotifier {
  final Set<FavoriteSignalKey> _favorites = {};

  Set<FavoriteSignalKey> get favorites => Set.unmodifiable(_favorites);

  bool isFavorite(FavoriteSignalKey key) {
    return _favorites.contains(key);
  }

  void addFavorite(FavoriteSignalKey key) {
    if (_favorites.add(key)) {
      notifyListeners();
    }
  }

  void removeFavorite(FavoriteSignalKey key) {
    if (_favorites.remove(key)) {
      notifyListeners();
    }
  }

  void toggleFavorite(FavoriteSignalKey key) {
    if (isFavorite(key)) {
      removeFavorite(key);
    } else {
      addFavorite(key);
    }
  }
}
