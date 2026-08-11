// HERE Editor BLoC — photo editing pipeline using the `image` package

import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'here_editor_event.dart';
import 'here_editor_state.dart';

class HereEditorBloc extends Bloc<HereEditorEvent, HereEditorState> {
  img.Image? _originalImage;
  static const int _maxWidth = 1080;

  HereEditorBloc() : super(const HereEditorState()) {
    on<EditorPhotoLoaded>(_onPhotoLoaded);
    on<EditorFilterApplied>(_onFilterApplied);
    on<EditorCropApplied>(_onCropApplied);
    on<EditorRotated>(_onRotated);
    on<EditorBrightnessChanged>(_onBrightnessChanged);
    on<EditorContrastChanged>(_onContrastChanged);
    on<EditorReset>(_onReset);
    on<EditorSave>(_onSave);
  }

  Future<void> _onPhotoLoaded(
    EditorPhotoLoaded event,
    Emitter<HereEditorState> emit,
  ) async {
    emit(state.copyWith(isProcessing: true));

    final decoded = img.decodeImage(Uint8List.fromList(event.bytes));
    if (decoded == null) {
      emit(state.copyWith(isProcessing: false));
      return;
    }

    // Resize to max width to keep processing fast
    _originalImage = decoded.width > _maxWidth
        ? img.copyResize(decoded, width: _maxWidth)
        : decoded;

    final outputBytes = img.encodeJpg(_originalImage!, quality: 90);

    emit(state.copyWith(
      originalBytes: event.bytes,
      editedBytes: outputBytes,
      isProcessing: false,
    ));
  }

  Future<void> _onFilterApplied(
    EditorFilterApplied event,
    Emitter<HereEditorState> emit,
  ) async {
    emit(state.copyWith(currentFilter: event.filter, isProcessing: true));
    final processed = await _applyAllEdits(
      filter: event.filter,
    );
    emit(state.copyWith(editedBytes: processed, isProcessing: false));
  }

  Future<void> _onCropApplied(
    EditorCropApplied event,
    Emitter<HereEditorState> emit,
  ) async {
    emit(state.copyWith(cropRect: event.cropRect, isProcessing: true));
    final processed = await _applyAllEdits(cropRect: event.cropRect);
    emit(state.copyWith(editedBytes: processed, isProcessing: false));
  }

  Future<void> _onRotated(
    EditorRotated event,
    Emitter<HereEditorState> emit,
  ) async {
    final newRotation = (state.rotationQuarters + 1) % 4;
    emit(state.copyWith(rotationQuarters: newRotation, isProcessing: true));
    final processed = await _applyAllEdits(rotationQuarters: newRotation);
    emit(state.copyWith(editedBytes: processed, isProcessing: false));
  }

  Future<void> _onBrightnessChanged(
    EditorBrightnessChanged event,
    Emitter<HereEditorState> emit,
  ) async {
    emit(state.copyWith(brightness: event.value, isProcessing: true));
    final processed = await _applyAllEdits(brightness: event.value);
    emit(state.copyWith(editedBytes: processed, isProcessing: false));
  }

  Future<void> _onContrastChanged(
    EditorContrastChanged event,
    Emitter<HereEditorState> emit,
  ) async {
    emit(state.copyWith(contrast: event.value, isProcessing: true));
    final processed = await _applyAllEdits(contrast: event.value);
    emit(state.copyWith(editedBytes: processed, isProcessing: false));
  }

  Future<void> _onReset(
    EditorReset event,
    Emitter<HereEditorState> emit,
  ) async {
    if (_originalImage == null) return;
    final outputBytes = img.encodeJpg(_originalImage!, quality: 90);
    emit(HereEditorState(
      originalBytes: state.originalBytes,
      editedBytes: outputBytes,
    ));
  }

  Future<void> _onSave(
    EditorSave event,
    Emitter<HereEditorState> emit,
  ) async {
    emit(state.copyWith(isProcessing: true));
    final processed = await _applyAllEdits();
    emit(state.copyWith(
      editedBytes: processed,
      isProcessing: false,
      isSaved: true,
    ));
  }

  // ─── Image Processing Pipeline ─────────────────────────────────────────────

  Future<List<int>> _applyAllEdits({
    HereFilterType? filter,
    dynamic cropRect,
    int? rotationQuarters,
    double? brightness,
    double? contrast,
  }) async {
    if (_originalImage == null) return state.editedBytes;

    final effectiveFilter = filter ?? state.currentFilter;
    final effectiveCrop = cropRect ?? state.cropRect;
    final effectiveRotation = rotationQuarters ?? state.rotationQuarters;
    final effectiveBrightness = brightness ?? state.brightness;
    final effectiveContrast = contrast ?? state.contrast;

    var result = img.Image.from(_originalImage!);

    // 1. Rotation
    if (effectiveRotation > 0) {
      for (var i = 0; i < effectiveRotation; i++) {
        result = img.copyRotate(result, angle: 90);
      }
    }

    // 2. Crop (using normalized rect)
    if (effectiveCrop != null) {
      final x = (effectiveCrop.left * result.width).round().clamp(0, result.width - 1);
      final y = (effectiveCrop.top * result.height).round().clamp(0, result.height - 1);
      final w = (effectiveCrop.width * result.width).round().clamp(1, result.width - x);
      final h = (effectiveCrop.height * result.height).round().clamp(1, result.height - y);
      result = img.copyCrop(result, x: x, y: y, width: w, height: h);
    }

    // 3. Brightness (-1.0 to 1.0 → mapped to -255..255)
    if (effectiveBrightness != 0.0) {
      final amount = (effectiveBrightness * 100).round();
      result = img.adjustColor(result, brightness: amount / 100);
    }

    // 4. Contrast (-1.0 to 1.0 → mapped to percentage)
    if (effectiveContrast != 0.0) {
      final amount = (effectiveContrast * 100).round();
      result = img.contrast(result, contrast: 100 + amount);
    }

    // 5. Filter
    result = _applyFilter(result, effectiveFilter);

    return img.encodeJpg(result, quality: 90);
  }

  img.Image _applyFilter(img.Image image, HereFilterType filter) {
    switch (filter) {
      case HereFilterType.none:
        return image;

      case HereFilterType.blackAndWhite:
        return img.grayscale(image);

      case HereFilterType.sepia:
        return img.sepia(image);

      case HereFilterType.warm:
        return img.adjustColor(image, gamma: 0.9, amount: 0.8);

      case HereFilterType.cool:
        return img.adjustColor(image, gamma: 1.1, amount: 0.8);

      case HereFilterType.vivid:
        return img.adjustColor(image, saturation: 1.5);

      case HereFilterType.fade:
        final faded = img.adjustColor(image, contrast: 0.85, brightness: 0.1);
        return img.adjustColor(faded, saturation: 0.7);
    }
  }
}
