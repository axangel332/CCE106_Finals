// lib/providers/checkout_provider.dart
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/shipping_address_model.dart';
import '../models/payment_method_model.dart';
import '../models/cart_model.dart';
import '../models/order_model.dart';
import '../services/auth_services.dart';

class CheckoutProvider with ChangeNotifier {
  ShippingAddress? _selectedAddress;
  PaymentMethod? _selectedPaymentMethod;
  String _deliveryNotes = '';
  bool _agreeToTerms = false;
  bool _isLoading = false;
  Cart? _cart;
  final double _deliveryFee = 50.0;
  final double _taxRate = 0.12; // 12% VAT

  // Getters
  ShippingAddress? get selectedAddress => _selectedAddress;
  PaymentMethod? get selectedPaymentMethod => _selectedPaymentMethod;
  String get deliveryNotes => _deliveryNotes;
  bool get agreeToTerms => _agreeToTerms;
  bool get isLoading => _isLoading;
  Cart? get cart => _cart;
  double get deliveryFee => _deliveryFee;
  double get taxRate => _taxRate;

  // Calculated getters
  double get subtotal {
    return _cart?.totalAmount ?? 0;
  }

  double get tax {
    return subtotal * _taxRate;
  }

  double get total {
    return subtotal + _deliveryFee + tax;
  }

  bool get isCheckoutReady {
    return _selectedAddress != null &&
        _selectedPaymentMethod != null &&
        _agreeToTerms &&
        (_cart?.items.isNotEmpty ?? false);
  }

  // Setters
  void setSelectedAddress(ShippingAddress address) {
    _selectedAddress = address;
    notifyListeners();
  }

  void setSelectedPaymentMethod(PaymentMethod method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  void setDeliveryNotes(String notes) {
    _deliveryNotes = notes;
    notifyListeners();
  }

  void setAgreeToTerms(bool value) {
    _agreeToTerms = value;
    notifyListeners();
  }

  void setCart(Cart cart) {
    _cart = cart;
    notifyListeners();
  }

  // Load user addresses
  Future<List<ShippingAddress>> loadUserAddresses(String userId) async {
    try {
      // This should be implemented in AuthService
      return [];
    } catch (e) {
      if (kDebugMode) {
        print('Error loading addresses: $e');
      }
      return [];
    }
  }

  // Save address
  Future<void> saveAddress(ShippingAddress address) async {
    try {
      // This should be implemented in AuthService
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error saving address: $e');
      }
      rethrow;
    }
  }

  // Delete address
  Future<void> deleteAddress(String addressId) async {
    try {
      // This should be implemented in AuthService
      if (_selectedAddress?.id == addressId) {
        _selectedAddress = null;
      }
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting address: $e');
      }
      rethrow;
    }
  }

  // Place order - UPDATED to match your Order model constructor
  Future<String> placeOrder({
    required String userId,
    required String userName,
    required String userEmail,
    required AuthService authService,
    required Future<void> Function() clearCartCallback,
  }) async {
    if (!isCheckoutReady) {
      throw Exception(
          'Checkout not ready. Please complete all required fields.');
    }

    if (_cart == null || _cart!.items.isEmpty) {
      throw Exception('Cart is empty');
    }

    _isLoading = true;
    notifyListeners();

    try {
      // Generate order ID
      final orderId =
          'ORD${Random().nextInt(999999).toString().padLeft(6, '0')}';

      // Convert shipping address to string format
      final addressString = _formatAddressToString(_selectedAddress!);

      // Create order using your Order model constructor
      final order = Order(
        id: orderId,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        items: _cart!.items,
        totalAmount: total, // Use total amount including fees and tax
        status: 'pending',
        orderDate: DateTime.now(),
        shippingAddress: addressString,
        paymentMethod: _selectedPaymentMethod!.name,
        notes: _deliveryNotes.isNotEmpty ? _deliveryNotes : null,
      );

      // Save order to Firestore using AuthService
      await authService.createOrder(order);

      // Clear the user's cart using the callback
      await clearCartCallback();

      // Reset checkout state
      _resetCheckoutState();

      return orderId;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Helper method to format shipping address to string
  String _formatAddressToString(ShippingAddress address) {
    final parts = [
      address.addressLine1,
      if (address.addressLine2.isNotEmpty) address.addressLine2,
      address.city,
      address.province,
      address.postalCode,
      address.country,
    ];
    return parts.where((part) => part.isNotEmpty).join(', ');
  }

  // Reset checkout state
  void _resetCheckoutState() {
    _selectedAddress = null;
    _selectedPaymentMethod = null;
    _deliveryNotes = '';
    _agreeToTerms = false;
    _cart = null;
    notifyListeners();
  }

  // Initialize checkout with cart
  void initializeCheckout(Cart cart) {
    _cart = cart;
    _loadDefaultAddress();
    notifyListeners();
  }

  Future<void> _loadDefaultAddress() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final addresses = await loadUserAddresses(user.uid);
        final defaultAddress = addresses.firstWhere(
          (address) => address.isDefault,
          orElse: () =>
              addresses.isNotEmpty ? addresses.first : ShippingAddress.empty(),
        );
        if (defaultAddress.id.isNotEmpty) {
          _selectedAddress = defaultAddress;
          notifyListeners();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading default address: $e');
      }
    }
  }
}
