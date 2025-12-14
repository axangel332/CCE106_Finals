import 'package:flutter/foundation.dart';
import '../models/cart_model.dart';
import '../services/auth_services.dart';

class CartProvider with ChangeNotifier {
  AuthService? _authService;
  Cart? _cart;
  bool _isLoading = false;
  String? _currentUserId;

  Cart? get cart => _cart;
  bool get isLoading => _isLoading;

  void setAuthService(AuthService authService) {
    _authService = authService;
  }

  void clearCartData() {
    _cart = null;
    _currentUserId = null;
    notifyListeners();
  }

  Future<void> loadCurrentUserCart() async {
    if (_authService == null || _authService!.currentUser == null) {
      _cart = null;
      _currentUserId = null;
      notifyListeners();
      return;
    }

    final userId = _authService!.currentUser!.uid;
    if (_currentUserId == userId && _cart != null) return;

    _isLoading = true;
    notifyListeners();

    try {
      _cart = await _authService!.getUserCart(userId);
      _currentUserId = userId;
    } catch (e) {
      if (kDebugMode) {
        print('Error loading cart for user $userId: $e');
      }
      _cart = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addToCart(CartItem newItem) async {
    if (_authService == null || _authService!.currentUser == null) {
      throw Exception('User not logged in');
    }

    final userId = _authService!.currentUser!.uid;

    if (_currentUserId != userId) {
      await loadCurrentUserCart();
    }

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
        updatedItems = List<CartItem>.from(_cart!.items);
        final existingItem = updatedItems[existingItemIndex];
        updatedItems[existingItemIndex] = existingItem.copyWith(
          quantity: existingItem.quantity + newItem.quantity,
        );
      } else {
        updatedItems = [..._cart!.items, newItem];
      }

      _cart = _cart!.copyWith(
        userId: userId,
        items: updatedItems,
        lastUpdated: DateTime.now(),
      );
    }

    await _authService!.updateUserCart(_cart!);
    notifyListeners();
  }

  Future<void> updateCartItemQuantity(String productId, int quantity) async {
    if (_authService == null || _authService!.currentUser == null) return;

    final userId = _authService!.currentUser!.uid;
    if (_currentUserId != userId) {
      await loadCurrentUserCart();
    }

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
        final existingItem = updatedItems[itemIndex];
        updatedItems[itemIndex] = existingItem.copyWith(
          quantity: quantity,
        );
      }

      _cart = _cart!.copyWith(
        items: updatedItems,
        lastUpdated: DateTime.now(),
      );
      await _authService!.updateUserCart(_cart!);
      notifyListeners();
    }
  }

  Future<void> removeFromCart(String productId) async {
    if (_authService == null || _authService!.currentUser == null) return;

    final userId = _authService!.currentUser!.uid;
    if (_currentUserId != userId) {
      await loadCurrentUserCart();
    }

    if (_cart == null) return;

    final updatedItems =
        _cart!.items.where((item) => item.productId != productId).toList();
    _cart = _cart!.copyWith(
      items: updatedItems,
      lastUpdated: DateTime.now(),
    );
    await _authService!.updateUserCart(_cart!);
    notifyListeners();
  }

  Future<void> clearCart() async {
    if (_authService == null || _authService!.currentUser == null) return;

    final userId = _authService!.currentUser!.uid;
    if (_currentUserId != userId) {
      await loadCurrentUserCart();
    }

    if (_cart == null) return;

    _cart = _cart!.copyWith(
      items: [],
      lastUpdated: DateTime.now(),
    );
    await _authService!.updateUserCart(_cart!);
    notifyListeners();
  }

  Future<void> clearCartAfterOrder() async {
    if (_authService == null || _authService!.currentUser == null) return;

    final userId = _authService!.currentUser!.uid;

    // Clear cart in Firestore
    await _authService!.clearUserCart(userId);

    // Clear local cart
    _cart = null;
    _currentUserId = null;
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
