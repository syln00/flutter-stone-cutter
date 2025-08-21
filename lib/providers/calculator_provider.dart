
import 'package:flutter/material.dart';
import '../models/slab.dart';
import '../models/product.dart';
import '../models/cut_result.dart';

// A helper class to represent a free rectangular area on the slab
class _Node {
  double x;
  double y;
  double width;
  double height;

  _Node(this.x, this.y, this.width, this.height);
}

class CalculatorProvider with ChangeNotifier {
  Slab _mainSlab = Slab(width: 2000, height: 1500);
  List<Product> _products = [
    Product(width: 800, height: 140, quantity: 2),
    Product(width: 300, height: 200, quantity: 1),
  ];
  CutResult? _cutResult;

  Slab get mainSlab => _mainSlab;
  List<Product> get products => _products;
  CutResult? get cutResult => _cutResult;

  void updateMainSlab({double? width, double? height}) {
    _mainSlab = Slab(
      width: width ?? _mainSlab.width,
      height: height ?? _mainSlab.height,
    );
    _cutResult = null; // Reset result when inputs change
    notifyListeners();
  }

  void addProduct() {
    _products.add(Product(width: 0, height: 0, quantity: 1));
    _cutResult = null;
    notifyListeners();
  }

  void removeProduct(int index) {
    _products.removeAt(index);
    _cutResult = null;
    notifyListeners();
  }

  void updateProduct(int index, {double? width, double? height, int? quantity}) {
    final product = _products[index];
    _products[index] = Product(
      width: width ?? product.width,
      height: height ?? product.height,
      quantity: quantity ?? product.quantity,
    );
    _cutResult = null;
    notifyListeners();
  }
  
  void _mergeProducts() {
    if (_products.length <= 1) return;

    final Map<String, Product> mergedMap = {};
    for (final product in _products) {
      if (product.width <= 0 || product.height <= 0 || product.quantity <= 0) continue;
      final key = '${product.width}x${product.height}';
      if (mergedMap.containsKey(key)) {
        final existing = mergedMap[key]!;
        mergedMap[key] = Product(
          width: product.width,
          height: product.height,
          quantity: existing.quantity + product.quantity,
        );
      } else {
        mergedMap[key] = product;
      }
    }
    _products = mergedMap.values.toList();
  }

  void calculate() {
    _mergeProducts();

    // 1. Expand products from quantity into a single list
    final List<Product> allProducts = [];
    for (final p in _products) {
      for (int i = 0; i < p.quantity; i++) {
        allProducts.add(Product(width: p.width, height: p.height, quantity: 1));
      }
    }

    // 2. Sort products: largest height, then largest width
    allProducts.sort((a, b) {
      if (a.height != b.height) {
        return b.height.compareTo(a.height);
      }
      return b.width.compareTo(a.width);
    });

    // 3. Pre-check for impossible cuts
    double totalProductArea = allProducts.fold(0.0, (sum, p) => sum + (p.width * p.height));
    if (totalProductArea > (_mainSlab.width * _mainSlab.height)) {
      _cutResult = CutResult(isSuccess: false, placedProducts: [], failedProducts: allProducts);
      notifyListeners();
      return;
    }

    // 4. Initialize algorithm
    final List<PlacedProduct> placedProducts = [];
    final List<Product> failedProducts = [];
    final List<_Node> spaces = [ _Node(0, 0, _mainSlab.width, _mainSlab.height) ];

    // 5. Placement loop
    for (final product in allProducts) {
      if (product.width <= 0 || product.height <= 0) continue; // Skip invalid products

      int bestFitSpaceIndex = -1;
      bool isRotated = false;

      // Find the best space for the current product using a First-Fit heuristic
      for (int i = 0; i < spaces.length; i++) {
        final space = spaces[i];
        // Try original orientation
        if (product.width <= space.width && product.height <= space.height) {
          bestFitSpaceIndex = i;
          isRotated = false;
          break;
        }
        // Try rotated orientation
        if (product.height <= space.width && product.width <= space.height) {
           bestFitSpaceIndex = i;
           isRotated = true;
           break;
        }
      }

      if (bestFitSpaceIndex != -1) {
        final bestFitNode = spaces[bestFitSpaceIndex];
        final double placedWidth = isRotated ? product.height : product.width;
        final double placedHeight = isRotated ? product.width : product.height;

        placedProducts.add(PlacedProduct(
          x: bestFitNode.x,
          y: bestFitNode.y,
          product: Product(width: placedWidth, height: placedHeight, quantity: 1),
        ));

        spaces.removeAt(bestFitSpaceIndex);

        // Split the remaining space into two new nodes
        // Node above the placed product
        if (bestFitNode.height > placedHeight) {
           spaces.add(_Node(
            bestFitNode.x,
            bestFitNode.y + placedHeight,
            bestFitNode.width,
            bestFitNode.height - placedHeight,
          ));
        }
        // Node to the right of the placed product
        if (bestFitNode.width > placedWidth) {
          spaces.add(_Node(
            bestFitNode.x + placedWidth,
            bestFitNode.y,
            bestFitNode.width - placedWidth,
            placedHeight,
          ));
        }
        
        // Sort spaces to prioritize smaller, lower-left ones (optional but can improve results)
        spaces.sort((a,b) {
          if (a.y != b.y) return a.y.compareTo(b.y);
          return a.x.compareTo(b.x);
        });

      } else {
        failedProducts.add(product);
      }
    }

    // 6. Finalize result
    if (failedProducts.isEmpty) {
      _cutResult = CutResult(
        isSuccess: true,
        placedProducts: placedProducts,
        remainingSlabs: spaces.map((s) => Slab(width: s.width, height: s.height)).toList(),
      );
    } else {
      _cutResult = CutResult(
        isSuccess: false,
        placedProducts: placedProducts,
        failedProducts: failedProducts,
      );
    }

    notifyListeners();
  }
}
