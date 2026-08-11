// HERE Editor BLoC States

import 'dart:ui';
import 'package:equatable/equatable.dart';
import 'here_editor_event.dart';

class HereEditorState extends Equatable {
  final List<int> originalBytes;
  final List<int> editedBytes;
  final HereFilterType currentFilter;
  final Rect? cropRect;
  final int rotationQuarters; // 0, 1, 2, 3 (×90°)
  final double brightness; // -1.0 to 1.0
  final double contrast;   // -1.0 to 1.0
  final bool isProcessing;
  final bool isSaved;

  const HereEditorState({
    this.originalBytes = const [],
    this.editedBytes = const [],
    this.currentFilter = HereFilterType.none,
    this.cropRect,
    this.rotationQuarters = 0,
    this.brightness = 0.0,
    this.contrast = 0.0,
    this.isProcessing = false,
    this.isSaved = false,
  });

  bool get hasEdits =>
      currentFilter != HereFilterType.none ||
      cropRect != null ||
      rotationQuarters != 0 ||
      brightness != 0.0 ||
      contrast != 0.0;

  HereEditorState copyWith({
    List<int>? originalBytes,
    List<int>? editedBytes,
    HereFilterType? currentFilter,
    Rect? cropRect,
    bool clearCropRect = false,
    int? rotationQuarters,
    double? brightness,
    double? contrast,
    bool? isProcessing,
    bool? isSaved,
  }) {
    return HereEditorState(
      originalBytes: originalBytes ?? this.originalBytes,
      editedBytes: editedBytes ?? this.editedBytes,
      currentFilter: currentFilter ?? this.currentFilter,
      cropRect: clearCropRect ? null : (cropRect ?? this.cropRect),
      rotationQuarters: rotationQuarters ?? this.rotationQuarters,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      isProcessing: isProcessing ?? this.isProcessing,
      isSaved: isSaved ?? this.isSaved,
    );
  }

  @override
  List<Object?> get props => [
        originalBytes.length,
        editedBytes.length,
        currentFilter,
        cropRect,
        rotationQuarters,
        brightness,
        contrast,
        isProcessing,
        isSaved,
      ];
}
