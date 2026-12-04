import 'package:flutter/foundation.dart';

import '../models/favorite_signal_key.dart';
import '../services/favorites_storage_service.dart';

class FavoritesController extends ChangeNotifier {
  FavoritesController({
    this._storageService,
    Set<FavoriteSignalKey> initialFavorites = const {},
  }) : _favorites = {...initialFavorites};

  final FavoritesStorageService? _storageService;
  final Set<FavoriteSignalKey> _favorites;

  Future<void> _pendingSave = Future<void>.value();

  Set<FavoriteSignalKey> get favorites => Set.unmodifiable(_favorites);

  bool isFavorite(FavoriteSignalKey key) {
    return _favorites.contains(key);
  }

  void addFavorite(FavoriteSignalKey key) {
    if (_favorites.add(key)) {
      _persistFavorites();
      notifyListeners();
    }
  }

  void removeFavorite(FavoriteSignalKey key) {
    if (_favorites.remove(key)) {
      _persistFavorites();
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

  void _persistFavorites() {
    final storageService = _storageService;

    if (storageService == null) {
      return;
    }

    final snapshot = Set<FavoriteSignalKey>.of(_favorites);

    _pendingSave = _pendingSave.then((_) async {
      try {
        await storageService.saveFavorites(snapshot);
      } catch (error) {
        debugPrint('Failed to save favorite signals: $error');
      }
    });
  }

  Future<void> waitForPendingSaves() => _pendingSave;
}
