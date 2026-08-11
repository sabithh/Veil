// HERE Editor BLoC Events

import 'dart:ui';
import 'package:equatable/equatable.dart';

abstract class HereEditorEvent extends Equatable {
  const HereEditorEvent();
  @override
  List<Object?> get props => [];
}

/// Initial photo bytes loaded from camera capture.
class EditorPhotoLoaded extends HereEditorEvent {
  final List<int> bytes;
  const EditorPhotoLoaded(this.bytes);
  @override
  List<Object?> get props => [bytes.length];
}

/// Apply a named filter.
class EditorFilterApplied extends HereEditorEvent {
  final HereFilterType filter;
  const EditorFilterApplied(this.filter);
  @override
  List<Object?> get props => [filter];
}

/// Apply a crop rectangle (normalized 0..1 fractions of the image).
class EditorCropApplied extends HereEditorEvent {
  final Rect cropRect;
  const EditorCropApplied(this.cropRect);
  @override
  List<Object?> get props => [cropRect];
}

/// Rotate the image 90° clockwise.
class EditorRotated extends HereEditorEvent {
  const EditorRotated();
}

/// Adjust brightness (-1.0 to 1.0, 0 = no change).
class EditorBrightnessChanged extends HereEditorEvent {
  final double value;
  const EditorBrightnessChanged(this.value);
  @override
  List<Object?> get props => [value];
}

/// Adjust contrast (-1.0 to 1.0, 0 = no change).
class EditorContrastChanged extends HereEditorEvent {
  final double value;
  const EditorContrastChanged(this.value);
  @override
  List<Object?> get props => [value];
}

/// Reset all edits back to the original photo.
class EditorReset extends HereEditorEvent {
  const EditorReset();
}

/// Bake all edits and produce the final JPEG bytes.
class EditorSave extends HereEditorEvent {
  const EditorSave();
}

// ─── Filter Types ────────────────────────────────────────────────────────────

enum HereFilterType {
  none,
  blackAndWhite,
  sepia,
  warm,
  cool,
  vivid,
  fade,
}

extension HereFilterTypeX on HereFilterType {
  String get displayName {
    switch (this) {
      case HereFilterType.none:
        return 'None';
      case HereFilterType.blackAndWhite:
        return 'B&W';
      case HereFilterType.sepia:
        return 'Sepia';
      case HereFilterType.warm:
        return 'Warm';
      case HereFilterType.cool:
        return 'Cool';
      case HereFilterType.vivid:
        return 'Vivid';
      case HereFilterType.fade:
        return 'Fade';
    }
  }
}
