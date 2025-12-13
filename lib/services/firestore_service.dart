import 'package:agriculture_test/models/payment_method_model.dart';
import 'package:agriculture_test/models/shipping_address_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../models/cart_model.dart';
import '../models/order_model.dart' as order_model;
import '../models/message_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add these collection references
  final CollectionReference _addressesCollection =
      FirebaseFirestore.instance.collection('shipping_addresses');

  final CollectionReference _ordersCollection =
      FirebaseFirestore.instance.collection('orders');

  // ========== USER METHODS ==========

  // Get user data
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  // Update user data
  Future<void> updateUserData(String userId, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(userId).update(data);
  }

  // ========== PRODUCT METHODS ==========

  // Get all available products
  Stream<List<Product>> getProducts() {
    return _firestore
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print('📦 Firestore snapshot: ${snapshot.docs.length} products');
      return snapshot.docs.map((doc) {
        try {
          final data = doc.data() as Map<String, dynamic>?;
          if (data == null) {
            return _createErrorProduct(doc.id);
          }

          // Create a new map with the data
          final productData = Map<String, dynamic>.from(data);
          productData['id'] = doc.id;

          // Ensure isAvailable field exists
          if (!productData.containsKey('isAvailable')) {
            productData['isAvailable'] = true;
          }

          // Ensure createdAt field exists
          if (!productData.containsKey('createdAt')) {
            productData['createdAt'] = Timestamp.now();
          }

          print('✅ Product parsed: ${productData['name']}');
          return Product.fromMap(productData, id: doc.id);
        } catch (e) {
          print('❌ Error parsing product ${doc.id}: $e');
          print('Raw data: ${doc.data()}');
          return _createErrorProduct(doc.id);
        }
      }).toList();
    });
  }

  // Helper method to create error product
  Product _createErrorProduct(String id) {
    return Product(
      id: id,
      supplierId: 'error',
      name: 'Error Loading Product',
      description: 'Could not load product details',
      category: 'Error',
      unitPrice: 0.0,
      stockQty: 0,
      imageUrl: '',
      discount: 0,
      isAvailable: false,
    );
  }

  // Get products by category
  Stream<List<Product>> getProductsByCategory(String category) {
    return _firestore
        .collection('products')
        .where('category', isEqualTo: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data == null) return _createErrorProduct(doc.id);
              final productData = Map<String, dynamic>.from(data);
              productData['id'] = doc.id;
              return Product.fromMap(productData, id: doc.id);
            }).toList());
  }

  // Get single product
  Future<Product?> getProduct(String productId) async {
    try {
      final doc = await _firestore.collection('products').doc(productId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) return null;

        final productData = Map<String, dynamic>.from(data);
        productData['id'] = doc.id;

        // Ensure isAvailable field exists
        if (!productData.containsKey('isAvailable')) {
          productData['isAvailable'] = true;
        }

        return Product.fromMap(productData, id: doc.id);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Add new product
  Future<void> addProduct(Product product) async {
    try {
      print('➕ Adding product: ${product.name}');

      final productData = product.toMap();

      // Ensure createdAt is set if not provided
      if (product.createdAt == null) {
        productData['createdAt'] = FieldValue.serverTimestamp();
      }

      await _firestore.collection('products').doc(product.id).set(productData);

      print('✅ Product added successfully: ${product.id}');
    } catch (e) {
      print('❌ Error adding product: $e');
      rethrow;
    }
  }

  // Update product
  Future<void> updateProduct(Product product) async {
    try {
      await _firestore
          .collection('products')
          .doc(product.id)
          .update(product.toMap());
    } catch (e) {
      print('❌ Error updating product: $e');
      rethrow;
    }
  }

  // Delete product
  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).delete();
    } catch (e) {
      print('❌ Error deleting product: $e');
      rethrow;
    }
  }

  // ========== CART METHODS ==========

  // Get user cart
  Future<Cart?> getUserCart(String userId) async {
    try {
      final doc = await _firestore.collection('carts').doc(userId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) return null;
        return Cart.fromMap({'userId': userId, ...data});
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Update user cart
  Future<void> updateUserCart(Cart cart) async {
    await _firestore.collection('carts').doc(cart.userId).set(cart.toMap());
  }

  // Delete user cart
  Future<void> deleteUserCart(String userId) async {
    await _firestore.collection('carts').doc(userId).delete();
  }

  // ========== ORDER METHODS ==========

  // Create new order (CHECKOUT VERSION)
  Future<void> createCheckoutOrder({
    required String orderId,
    required String userId,
    required String userName,
    required String userEmail,
    required List<CartItem> items,
    required ShippingAddress shippingAddress,
    required PaymentMethod paymentMethod,
    required double subtotal,
    required double deliveryFee,
    required double tax,
    required double total,
    String? notes,
  }) async {
    try {
      final orderData = {
        'id': orderId,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'items': items.map((item) => item.toMap()).toList(),
        'shippingAddress': shippingAddress.toMap(),
        'paymentMethod': paymentMethod.toMap(),
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'tax': tax,
        'total': total,
        'notes': notes,
        'status': 'pending',
        'orderDate': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _ordersCollection.doc(orderId).set(orderData);
      print('✅ Checkout order created successfully: $orderId');
    } catch (e) {
      print('❌ Error creating checkout order: $e');
      rethrow;
    }
  }

  // Original createOrder method
  Future<void> createOrder(order_model.Order order) async {
    try {
      await _firestore.collection('orders').doc(order.id).set(order.toMap());
      print('✅ Original order created successfully: ${order.id}');
    } catch (e) {
      print('❌ Error creating order: $e');
      rethrow;
    }
  }

  // Get user orders
  Stream<List<order_model.Order>> getUserOrders(String userId) {
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data == null) {
                return order_model.Order(
                  id: doc.id,
                  userId: 'error',
                  userName: 'Error',
                  userEmail: 'error@example.com',
                  items: [],
                  totalAmount: 0,
                  status: 'error',
                  orderDate: DateTime.now(),
                  shippingAddress: '',
                  paymentMethod: '',
                );
              }
              final orderData = Map<String, dynamic>.from(data);
              orderData['id'] = doc.id;
              return order_model.Order.fromMap(orderData);
            }).toList());
  }

  // Get all orders (for admin)
  Stream<List<order_model.Order>> getAllOrders() {
    return _firestore
        .collection('orders')
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data == null) {
                return order_model.Order(
                  id: doc.id,
                  userId: 'error',
                  userName: 'Error',
                  userEmail: 'error@example.com',
                  items: [],
                  totalAmount: 0,
                  status: 'error',
                  orderDate: DateTime.now(),
                  shippingAddress: '',
                  paymentMethod: '',
                );
              }
              final orderData = Map<String, dynamic>.from(data);
              orderData['id'] = doc.id;
              return order_model.Order.fromMap(orderData);
            }).toList());
  }

  // Get orders by status
  Stream<List<order_model.Order>> getOrdersByStatus(String status) {
    return _firestore
        .collection('orders')
        .where('status', isEqualTo: status)
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data == null) {
                return order_model.Order(
                  id: doc.id,
                  userId: 'error',
                  userName: 'Error',
                  userEmail: 'error@example.com',
                  items: [],
                  totalAmount: 0,
                  status: 'error',
                  orderDate: DateTime.now(),
                  shippingAddress: '',
                  paymentMethod: '',
                );
              }
              final orderData = Map<String, dynamic>.from(data);
              orderData['id'] = doc.id;
              return order_model.Order.fromMap(orderData);
            }).toList());
  }

  // Update order status
  Future<void> updateOrderStatus(String orderId, String status) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get single order
  Future<order_model.Order?> getOrder(String orderId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) return null;
        final orderData = Map<String, dynamic>.from(data);
        orderData['id'] = doc.id;
        return order_model.Order.fromMap(orderData);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ========== MESSAGE/CHAT METHODS ==========

  // Get chat messages for a user
  Stream<List<Message>> getChatMessages(String userId) {
    return _firestore
        .collection('chats')
        .doc(userId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data == null) {
                return Message(
                  id: doc.id,
                  userId: 'error',
                  userName: 'Error',
                  message: 'Error loading message',
                  timestamp: DateTime.now(),
                  isAdmin: false,
                  isRead: true,
                );
              }
              final messageData = Map<String, dynamic>.from(data);
              messageData['id'] = doc.id;
              return Message.fromMap(messageData);
            }).toList());
  }

  // Send message
  Future<void> sendMessage(Message message) async {
    await _firestore
        .collection('chats')
        .doc(message.userId)
        .collection('messages')
        .doc(message.id)
        .set(message.toMap());

    // Update last message timestamp in chat document
    await _firestore.collection('chats').doc(message.userId).set({
      'lastMessage': message.message,
      'lastMessageTime': message.timestamp.millisecondsSinceEpoch,
      'lastMessageBy': message.isAdmin ? 'admin' : 'user',
      'userName': message.userName,
    }, SetOptions(merge: true));
  }

  // Get all chats (for admin)
  Stream<List<Map<String, dynamic>>> getChatList() {
    return _firestore
        .collection('chats')
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return {
                'userId': doc.id,
                'userName': data['userName'] ?? 'Unknown User',
                'lastMessage': data['lastMessage'] ?? '',
                'lastMessageTime': data['lastMessageTime'] ?? 0,
                'lastMessageBy': data['lastMessageBy'] ?? 'user',
                'unreadCount': data['unreadCount'] ?? 0,
              };
            }).toList());
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String userId) async {
    final messages = await _firestore
        .collection('chats')
        .doc(userId)
        .collection('messages')
        .where('isAdmin', isEqualTo: false)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (final doc in messages.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ========== CATEGORY METHODS ==========

  // Get all categories
  Stream<List<String>> getCategories() {
    return _firestore.collection('products').snapshots().map((snapshot) {
      final categories = <String>{};
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final category = data['category'] as String?;
        if (category != null && category.isNotEmpty) {
          categories.add(category);
        }
      }
      return categories.toList()..sort();
    });
  }

  // ========== FAVORITE METHODS ==========

  // Get user favorites
  Future<List<String>> getUserFavorites(String userId) async {
    try {
      final doc = await _firestore.collection('favorites').doc(userId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        return List<String>.from(data?['productIds'] ?? []);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Add to favorites
  Future<void> addToFavorites(String userId, String productId) async {
    await _firestore.collection('favorites').doc(userId).set({
      'productIds': FieldValue.arrayUnion([productId]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Remove from favorites
  Future<void> removeFromFavorites(String userId, String productId) async {
    await _firestore.collection('favorites').doc(userId).set({
      'productIds': FieldValue.arrayRemove([productId]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Check if product is favorite
  Future<bool> isProductFavorite(String userId, String productId) async {
    final favorites = await getUserFavorites(userId);
    return favorites.contains(productId);
  }

  // ========== ANALYTICS METHODS ==========

  // Get product statistics
  Future<Map<String, dynamic>> getProductStats() async {
    final products = await _firestore.collection('products').get();

    int totalProducts = products.size;
    int outOfStock = 0;
    int lowStock = 0;

    for (final doc in products.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final stock = data['stockQty'] as int? ?? data['stock'] as int? ?? 0;
      if (stock == 0)
        outOfStock++;
      else if (stock <= 10) lowStock++;
    }

    return {
      'totalProducts': totalProducts,
      'outOfStock': outOfStock,
      'lowStock': lowStock,
      'inStock': totalProducts - outOfStock,
    };
  }

  // Get order statistics
  Future<Map<String, dynamic>> getOrderStats() async {
    final orders = await _firestore.collection('orders').get();

    int totalOrders = orders.size;
    int pending = 0;
    int confirmed = 0;
    int shipped = 0;
    int delivered = 0;
    double totalRevenue = 0;

    for (final doc in orders.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] as String? ?? 'pending';
      final amount = (data['totalAmount'] as num? ?? 0).toDouble();

      switch (status) {
        case 'pending':
          pending++;
          break;
        case 'confirmed':
          confirmed++;
          break;
        case 'shipped':
          shipped++;
          totalRevenue += amount;
          break;
        case 'delivered':
          delivered++;
          totalRevenue += amount;
          break;
      }
    }

    return {
      'totalOrders': totalOrders,
      'pending': pending,
      'confirmed': confirmed,
      'shipped': shipped,
      'delivered': delivered,
      'totalRevenue': totalRevenue,
    };
  }

  // ========== ADDRESS METHODS ==========

  // Get user addresses - FIXED THIS METHOD
  Future<List<ShippingAddress>> getUserAddresses(String userId) async {
    try {
      print('🔍 Loading addresses for user: $userId');

      final snapshot = await _addressesCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final addresses = snapshot.docs
          .map((doc) {
            final data =
                doc.data() as Map<String, dynamic>?; // FIXED: Added type cast
            if (data == null) {
              print('⚠️ Address document ${doc.id} has null data');
              return ShippingAddress.empty();
            }
            // Create a new map with the id
            final addressData = Map<String, dynamic>.from(data);
            addressData['id'] = doc.id;

            // Validate required fields
            if (addressData['fullName'] == null ||
                addressData['fullName'].toString().isEmpty) {
              print('⚠️ Address ${doc.id} missing fullName');
            }

            return ShippingAddress.fromMap(addressData);
          })
          .where((address) => address.id.isNotEmpty)
          .toList();

      print('📋 Found ${addresses.length} addresses for user: $userId');
      return addresses;
    } catch (e) {
      print('❌ Error loading addresses: $e');
      print('📋 Stack trace: ${e.toString()}');
      return [];
    }
  }

  // Save address
  Future<void> saveUserAddress(ShippingAddress address) async {
    try {
      print('💾 Saving address for user: ${address.userId}');
      print('📝 Address data: ${address.toMap()}');

      // Check if the address ID is valid
      if (address.id.isEmpty) {
        print('⚠️ Address ID is empty, generating new ID');
        final newId = DateTime.now().millisecondsSinceEpoch.toString();
        final updatedAddress = address.copyWith(id: newId);
        await _addressesCollection.doc(newId).set(updatedAddress.toMap());
      } else {
        await _addressesCollection.doc(address.id).set(address.toMap());
      }

      print('✅ Address saved successfully: ${address.id}');
    } catch (e) {
      print('❌ Error saving address: $e');
      print('📋 Stack trace: ${e.toString()}');
      rethrow;
    }
  }

  // Delete address
  Future<void> deleteUserAddress(String addressId) async {
    try {
      await _addressesCollection.doc(addressId).delete();
    } catch (e) {
      print('Error deleting address: $e');
      rethrow;
    }
  }

  // Clear user cart
  Future<void> clearUserCart(String userId) async {
    try {
      await _firestore.collection('carts').doc(userId).update({
        'items': [],
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      print('✅ Cart cleared for user: $userId');
    } catch (e) {
      print('❌ Error clearing cart: $e');
      rethrow;
    }
  }

  // ========== NEW METHOD: INITIALIZE TEST DATA ==========

  // Initialize test data
  Future<void> initializeTestData() async {
    try {
      print('🔄 Initializing test data...');

      // Check if products exist
      final productsSnapshot = await _firestore.collection('products').get();

      if (productsSnapshot.docs.isEmpty) {
        print('📝 Creating test products...');

        final testProducts = [
          Product(
            id: 'test_product_1',
            supplierId: 'test_supplier_1',
            name: 'Fresh Organic Tomatoes',
            description: 'Locally grown organic tomatoes, rich in flavor',
            category: 'Vegetables',
            unitPrice: 2.99,
            stockQty: 50,
            imageUrl:
                'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400&h=300&fit=crop',
            discount: 0,
            isAvailable: true,
            createdAt: DateTime.now(),
          ),
          Product(
            id: 'test_product_2',
            supplierId: 'test_supplier_2',
            name: 'Sweet Apples',
            description: 'Fresh sweet apples from local orchard',
            category: 'Fruits',
            unitPrice: 3.49,
            stockQty: 30,
            imageUrl:
                'https://images.unsplash.com/photo-1568702846914-96b305d2aaeb?w=400&h=300&fit=crop',
            discount: 10,
            isAvailable: true,
            createdAt: DateTime.now(),
          ),
          Product(
            id: 'test_product_3',
            supplierId: 'test_supplier_3',
            name: 'Organic Milk',
            description: 'Fresh organic milk from grass-fed cows',
            category: 'Dairy',
            unitPrice: 4.99,
            stockQty: 20,
            imageUrl:
                'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=400&h=300&fit=crop',
            discount: 5,
            isAvailable: true,
            createdAt: DateTime.now(),
          ),
          Product(
            id: 'test_product_4',
            supplierId: 'test_supplier_4',
            name: 'Whole Wheat Bread',
            description: 'Freshly baked whole wheat bread',
            category: 'Bakery',
            unitPrice: 3.99,
            stockQty: 25,
            imageUrl:
                'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&h=300&fit=crop',
            discount: 0,
            isAvailable: true,
            createdAt: DateTime.now(),
          ),
        ];

        for (var product in testProducts) {
          await addProduct(product);
        }

        print('✅ Test products created successfully');
      } else {
        print('📊 Existing products found: ${productsSnapshot.docs.length}');

        // Ensure existing products have isAvailable field
        final batch = _firestore.batch();
        for (final doc in productsSnapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          if (!data.containsKey('isAvailable')) {
            batch.update(doc.reference, {'isAvailable': true});
          }
          if (!data.containsKey('createdAt')) {
            batch.update(doc.reference, {'createdAt': Timestamp.now()});
          }
        }

        await batch.commit();
        print('🔄 Updated existing products with missing fields');
      }
    } catch (e) {
      print('❌ Error initializing test data: $e');
    }
  }
}
