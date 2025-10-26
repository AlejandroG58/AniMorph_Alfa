import 'dart:io';
import 'package:flutter/foundation.dart';
// Usa la ruta real de tu app:
import 'package:animorph_app/models/anime_image.dart';
import 'package:animorph_app/services/api_service.dart';

class AnimeImagesProvider with ChangeNotifier {
  List<AnimeImage> _images = [];
  bool _isLoading = false;
  AnimeImage? _currentImage;

  List<AnimeImage> get images => _images;
  bool get isLoading => _isLoading;
  AnimeImage? get currentImage => _currentImage;

  Future<void> transformImage(File imageFile, String style, String token) async {
    _isLoading = true;
    notifyListeners();
    try {
      final image = await ApiService.transformImage(imageFile, style, token);
      _currentImage = image;
      _images.insert(0, image);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadHistory(String token) async {
    _isLoading = true;
    notifyListeners();
    try {
      _images = await ApiService.getHistory(token);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteImage(int imageId, String token) async {
    await ApiService.deleteImage(imageId, token);
    _images.removeWhere((img) => img.id == imageId);
    notifyListeners();
  }
}
