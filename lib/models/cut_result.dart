
import './product.dart';
import './slab.dart';

/// Represents a product that has been placed on the main slab.
class PlacedProduct {
  final double x;
  final double y;
  final Product product;

  PlacedProduct({
    required this.x,
    required this.y,
    required this.product,
  });
}

/// Holds the result of the cutting calculation.
class CutResult {
  final bool isSuccess;
  final List<PlacedProduct> placedProducts;
  final List<Slab> remainingSlabs;
  final List<Product> failedProducts;

  CutResult({
    this.isSuccess = false,
    this.placedProducts = const [],
    this.remainingSlabs = const [],
    this.failedProducts = const [],
  });
}
