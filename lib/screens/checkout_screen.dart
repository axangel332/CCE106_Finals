// lib/screens/checkout_screen.dart
import 'package:agriculture_test/services/auth_services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../providers/checkout_provider.dart';
import '../providers/cart_provider.dart';
import '../models/shipping_address_model.dart';
import '../models/payment_method_model.dart';
import '../screens/address_form_screen.dart';
import '../screens/order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late CheckoutProvider _checkoutProvider;
  late CartProvider _cartProvider;
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  List<ShippingAddress> _userAddresses = [];
  bool _isLoadingAddresses = false;

  @override
  void initState() {
    super.initState();
    _checkoutProvider = Provider.of<CheckoutProvider>(context, listen: false);
    _cartProvider = Provider.of<CartProvider>(context, listen: false);
    _loadUserAddresses();
  }

  Future<void> _loadUserAddresses() async {
    if (_currentUser == null) return;

    setState(() => _isLoadingAddresses = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      _userAddresses = await authService.getUserAddresses(_currentUser.uid);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load addresses: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingAddresses = false);
    }
  }

  void _showAddressForm({ShippingAddress? address}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddressFormScreen(
          address: address,
          onSaved: () {
            _loadUserAddresses();
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Future<void> _placeOrder() async {
    if (!_checkoutProvider.isCheckoutReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields')),
      );
      return;
    }

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);

      final orderId = await _checkoutProvider.placeOrder(
        userId: _currentUser!.uid,
        userName: _currentUser.displayName ?? _currentUser.email!.split('@')[0],
        userEmail: _currentUser.email!,
        authService: authService,
        clearCartCallback: () async {
          // Clear the cart
          await cartProvider.clearCartAfterOrder();
        },
      );

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OrderConfirmationScreen(orderId: orderId),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to place order: $e')),
        );
      }
    }
  }

  Widget _buildAddressSection() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Shipping Address',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add, color: Colors.green),
                  onPressed: () => _showAddressForm(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_isLoadingAddresses)
              const Center(child: CircularProgressIndicator()),
            if (!_isLoadingAddresses && _userAddresses.isEmpty)
              _buildNoAddress(),
            if (!_isLoadingAddresses && _userAddresses.isNotEmpty)
              _buildAddressList(),
            const SizedBox(height: 8),
            if (_checkoutProvider.selectedAddress != null)
              _buildSelectedAddress(),
          ],
        ),
      ),
    );
  }

  Widget _buildNoAddress() {
    return Column(
      children: [
        const Text('No addresses saved'),
        const SizedBox(
          height: 16,
        ),
        ElevatedButton.icon(
          onPressed: () => _showAddressForm(),
          icon: const Icon(Icons.add_location),
          label: const Text('Add Address'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildAddressList() {
    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _userAddresses.length,
        itemBuilder: (context, index) {
          final address = _userAddresses[index];
          return Container(
            width: 200,
            margin: const EdgeInsets.only(right: 8),
            child: Card(
              color: _checkoutProvider.selectedAddress?.id == address.id
                  ? Colors.green[50]
                  : null,
              child: InkWell(
                onTap: () => _checkoutProvider.setSelectedAddress(address),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  address.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              if (address.isDefault)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Default',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 10),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            address.shortAddress,
                            style: const TextStyle(fontSize: 12),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 25),
                            onPressed: () => _showAddressForm(address: address),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete,
                                size: 25, color: Colors.red),
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete Address'),
                                  content: const Text(
                                      'Are you sure you want to delete this address?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Delete',
                                          style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                try {
                                  // Use AuthService directly instead of CheckoutProvider
                                  final authService = Provider.of<AuthService>(
                                      context,
                                      listen: false);
                                  await authService
                                      .deleteUserAddress(address.id);

                                  // If deleting the currently selected address, clear selection
                                  if (_checkoutProvider.selectedAddress?.id ==
                                      address.id) {
                                    _checkoutProvider.setSelectedAddress(
                                        ShippingAddress.empty());
                                  }

                                  // Reload addresses
                                  await _loadUserAddresses();

                                  // Show success message
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Address deleted successfully'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Failed to delete address: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              }
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedAddress() {
    final address = _checkoutProvider.selectedAddress!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                address.fullName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                address.phoneNumber,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(address.addressLine1),
          if (address.addressLine2.isNotEmpty) Text(address.addressLine2),
          Text('${address.city}, ${address.province} ${address.postalCode}'),
          Text(address.country),
        ],
      ),
    );
  }

  Widget _buildPaymentSection() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PaymentMethod.defaultMethods.map((method) {
                return ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(method.iconData, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Text(method.name),
                    ],
                  ),
                  selected:
                      _checkoutProvider.selectedPaymentMethod?.id == method.id,
                  onSelected: (selected) {
                    if (selected) {
                      _checkoutProvider.setSelectedPaymentMethod(method);
                    }
                  },
                  selectedColor: method.color,
                  backgroundColor: Colors.grey[200],
                  labelStyle: TextStyle(
                    color:
                        _checkoutProvider.selectedPaymentMethod?.id == method.id
                            ? Colors.white
                            : Colors.black,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            if (_checkoutProvider.selectedPaymentMethod != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blue),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _checkoutProvider.selectedPaymentMethod!.iconData,
                      color: _checkoutProvider.selectedPaymentMethod!.color,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _checkoutProvider.selectedPaymentMethod!.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            _checkoutProvider
                                .selectedPaymentMethod!.description,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSummaryRow('Subtotal', _checkoutProvider.subtotal),
            _buildSummaryRow('Delivery Fee', _checkoutProvider.deliveryFee),
            _buildSummaryRow('Tax (12% VAT)', _checkoutProvider.tax),
            const Divider(),
            _buildSummaryRow(
              'Total',
              _checkoutProvider.total,
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '₱${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? Colors.green : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryNotes() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delivery Instructions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Any special instructions for delivery...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: _checkoutProvider.setDeliveryNotes,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTermsAgreement() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Checkbox(
            value: _checkoutProvider.agreeToTerms,
            onChanged: (value) =>
                _checkoutProvider.setAgreeToTerms(value ?? false),
          ),
          Expanded(
            child: RichText(
              text: const TextSpan(
                style: TextStyle(color: Colors.black),
                children: [
                  TextSpan(text: 'I agree to the '),
                  TextSpan(
                    text: 'Terms and Conditions',
                    style: TextStyle(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy',
                    style: TextStyle(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        iconTheme: const IconThemeData(color: Colors.green),
      ),
      body: Consumer<CheckoutProvider>(
        builder: (context, checkoutProvider, child) {
          if (_cartProvider.cart == null || _cartProvider.cart!.items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your cart is empty',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.shopping_bag),
                    label: const Text('Continue Shopping'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            );
          }

          return Form(
            key: _formKey,
            child: ListView(
              children: [
                _buildAddressSection(),
                _buildPaymentSection(),
                _buildOrderSummary(),
                _buildDeliveryNotes(),
                _buildTermsAgreement(),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: checkoutProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: checkoutProvider.isCheckoutReady
                              ? _placeOrder
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[700],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Place Order',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
