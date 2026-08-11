// Veil Expression Model
// Enum of detectable facial expressions + JSON serialization helpers.

import 'package:equatable/equatable.dart';

/// Facial expressions detectable by the on-device FER model.
enum Expression {
  smiling,
  laughing,
  sad,
  angry,
  surprised,
  neutral,
  ignoring,
  bored,
  none, // no face detected or camera off
}

/// Human-readable labels and emoji for each expression.
extension ExpressionMeta on Expression {
  String get label => switch (this) {
        Expression.smiling   => 'Smiling',
        Expression.laughing  => 'Laughing',
        Expression.sad       => 'Sad',
        Expression.angry     => 'Angry',
        Expression.surprised => 'Surprised',
        Expression.neutral   => 'Neutral',
        Expression.ignoring  => 'Ignoring',
        Expression.bored     => 'Bored',
        Expression.none      => 'No face',
      };

  String get emoji => switch (this) {
        Expression.smiling   => '😊',
        Expression.laughing  => '😂',
        Expression.sad       => '😢',
        Expression.angry     => '😠',
        Expression.surprised => '😮',
        Expression.neutral   => '😐',
        Expression.ignoring  => '🙄',
        Expression.bored     => '😴',
        Expression.none      => '🚫',
      };

  /// Map FER model output index (0..6 for 7-class FER2013) to our enum.
  /// Standard FER2013 classes: angry, disgust, fear, happy, sad, surprise, neutral.
  /// We map disgust → angry, fear → surprised for simplicity.
  static Expression fromModelIndex(int index) => switch (index) {
        0 => Expression.angry,       // angry
        1 => Expression.angry,       // disgust → angry
        2 => Expression.surprised,   // fear → surprised
        3 => Expression.smiling,     // happy
        4 => Expression.sad,         // sad
        5 => Expression.surprised,   // surprise
        6 => Expression.neutral,     // neutral
        _ => Expression.none,
      };
}

/// JSON key used in transport frames.
extension ExpressionSerialization on Expression {
  String toJson() => name;

  static Expression fromJson(String name) {
    for (final e in Expression.values) {
      if (e.name == name) return e;
    }
    return Expression.none;
  }
}

/// Snapshot of a detected expression with confidence.
class ExpressionSnapshot extends Equatable {
  final Expression expression;
  final double confidence;
  final DateTime timestamp;

  const ExpressionSnapshot({
    required this.expression,
    required this.confidence,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [expression, confidence, timestamp];
}
