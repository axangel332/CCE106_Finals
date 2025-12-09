import 'package:flutter/foundation.dart';
import '../models/cart_model.dart';
import '../services/firestore_service.dart';

class CartProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  Cart? _cart;
  bool _isLoading = false;

  Cart? get cart => _cart;
  bool get isLoading => _isLoading;

  Future<void> loadUserCart(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _cart = await _firestoreService.getUserCart(userId);
    } catch (e) {
      if (kDebugMode) {
        print('Error loading cart: $e');
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addToCart(String userId, CartItem item) async {
    if (_cart == null) {
      _cart = Cart(
        userId: userId,
        items: [item],
        lastUpdated: DateTime.now(),
      );
    } else {
      final existingItemIndex = _cart!.items.indexWhere(
        (cartItem) => cartItem.productId == item.productId,
      );

      List<CartItem> updatedItems;
      if (existingItemIndex != -1) {
        updatedItems = List<CartItem>.from(_cart!.items);
        updatedItems[existingItemIndex] = CartItem(
          productId: updatedItems[existingItemIndex].productId,
          productName: updatedItems[existingItemIndex].productName,
          price: updatedItems[existingItemIndex].price,
          imageUrl: updatedItems[existingItemIndex].imageUrl,
          quantity: updatedItems[existingItemIndex].quantity + item.quantity,
        );
      } else {
        updatedItems = [..._cart!.items, item];
      }

      _cart = _cart!.copyWith(
        items: updatedItems,
        lastUpdated: DateTime.now(),
      );
    }

    await _firestoreService.updateUserCart(_cart!);
    notifyListeners();
  }

  Future<void> updateCartItemQuantity(String productId, int quantity) async {
    if (_cart == null) return;

    final itemIndex = _cart!.items.indexWhere(
      (item) => item.productId == productId,
    );

    if (itemIndex != -1) {
      List<CartItem> updatedItems;
      if (quantity <= 0) {
        updatedItems = List<CartItem>.from(_cart!.items);
        updatedItems.removeAt(itemIndex);
      } else {
        updatedItems = List<CartItem>.from(_cart!.items);
        updatedItems[itemIndex] = CartItem(
          productId: updatedItems[itemIndex].productId,
          productName: updatedItems[itemIndex].productName,
          price: updatedItems[itemIndex].price,
          imageUrl: updatedItems[itemIndex].imageUrl,
          quantity: quantity,
        );
      }

      _cart = _cart!.copyWith(
        items: updatedItems,
        lastUpdated: DateTime.now(),
      );
      await _firestoreService.updateUserCart(_cart!);
      notifyListeners();
    }
  }

  Future<void> removeFromCart(String productId) async {
    if (_cart == null) return;

    final updatedItems =
        _cart!.items.where((item) => item.productId != productId).toList();
    _cart = _cart!.copyWith(
      items: updatedItems,
      lastUpdated: DateTime.now(),
    );
    await _firestoreService.updateUserCart(_cart!);
    notifyListeners();
  }

  Future<void> clearCart() async {
    if (_cart == null) return;

    _cart = _cart!.copyWith(
      items: [],
      lastUpdated: DateTime.now(),
    );
    await _firestoreService.updateUserCart(_cart!);
    notifyListeners();
  }

  double getTotalAmount() {
    return _cart?.totalAmount ?? 0;
  }

  int getTotalItems() {
    return _cart?.totalItems ?? 0;
  }
}
