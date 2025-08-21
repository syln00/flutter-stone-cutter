
import 'package:flutter/foundation.dart';

/// Represents a finished product to be cut from the slab.
@immutable
class Product {
  final double width;
  final double height;
  final int quantity;

  const Product({
    required this.width,
    required this.height,
    this.quantity = 1,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Product &&
      other.width == width &&
      other.height == height;
  }

  @override
  int get hashCode => width.hashCode ^ height.hashCode;
}
