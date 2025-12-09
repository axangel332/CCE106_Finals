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

  Future<void> addToCart(String userId, CartItem newItem) async {
    if (_cart == null) {
      _cart = Cart(
        userId: userId,
        items: [newItem],
        lastUpdated: DateTime.now(),
      );
    } else {
      final existingItemIndex = _cart!.items.indexWhere(
        (cartItem) => cartItem.productId == newItem.productId,
      );

      List<CartItem> updatedItems;
      if (existingItemIndex != -1) {
        // Update existing item quantity
        updatedItems = List<CartItem>.from(_cart!.items);
        final existingItem = updatedItems[existingItemIndex];
        updatedItems[existingItemIndex] = existingItem.copyWith(
          quantity: existingItem.quantity + newItem.quantity,
        );
      } else {
        // Add new item
        updatedItems = [..._cart!.items, newItem];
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
        // Remove item if quantity is 0 or less
        updatedItems = List<CartItem>.from(_cart!.items);
        updatedItems.removeAt(itemIndex);
      } else {
        // Update quantity
        updatedItems = List<CartItem>.from(_cart!.items);
        final existingItem = updatedItems[itemIndex];
        updatedItems[itemIndex] = existingItem.copyWith(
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

  bool isProductInCart(String productId) {
    return _cart?.items.any((item) => item.productId == productId) ?? false;
  }

  int getProductQuantity(String productId) {
    final item = _cart?.items.firstWhere(
      (item) => item.productId == productId,
      orElse: () => CartItem(
        productId: '',
        productName: '',
        price: 0,
        imageUrl: '',
        quantity: 0,
      ),
    );
    return item?.quantity ?? 0;
  }
}
