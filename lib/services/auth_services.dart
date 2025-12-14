// lib/services/auth_services.dart
import 'package:agriculture_test/models/cart_model.dart';
import 'package:agriculture_test/models/message_model.dart';
import 'package:agriculture_test/models/order_model.dart' as order_model;
import 'package:agriculture_test/models/product_model.dart';
import 'package:agriculture_test/models/shipping_address_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Add this method to create an empty cart for new users
  Future<void> createUserCart(String userId) async {
    try {
      final cart = Cart(
        userId: userId,
        items: [],
        lastUpdated: DateTime.now(),
      );
      await _firestore.collection('carts').doc(userId).set(cart.toMap());
    } catch (e) {
      print('❌ Error creating user cart: $e');
    }
  }

  Future<String?> signInWithGoogle() async {
    try {
      print('🔄 Starting Google Sign-In...');

      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
      );

      await googleSignIn.signOut();

      print('🔄 Requesting Google Sign-In...');
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        print('❌ User cancelled Google Sign-In');
        return "Sign-in cancelled by user";
      }

      print('✅ Google user: ${googleUser.email}');
      print('✅ Google user ID: ${googleUser.id}');

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      print('✅ Google auth tokens received');

      if (googleAuth.idToken == null) {
        print('❌ No ID token received from Google');
        return "Google authentication failed - no ID token";
      }

      if (googleAuth.accessToken == null) {
        print('❌ No access token received from Google');
        return "Google authentication failed - no access token";
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      print('🔄 Signing in to Firebase...');
      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      final User? user = userCredential.user;

      if (user == null) {
        print('❌ Firebase returned null user');
        return "Firebase authentication failed";
      }

      print('✅ Firebase user: ${user.uid}');
      print('✅ User email: ${user.email}');

      // Check if user exists in Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        // Create user document for new Google user
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'fullName': user.displayName ?? 'Google User',
          'phone': user.phoneNumber ?? '',
          'address': '',
          'isAdmin': isAdminEmail(user.email ?? ''),
          'userType': isAdminEmail(user.email ?? '') ? 'admin' : 'customer',
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
          'authProvider': 'google',
        });

        // Create an empty cart for the new Google user
        await createUserCart(user.uid);
      } else {
        // Update last login for existing user
        await _firestore.collection('users').doc(user.uid).update({
          'lastLogin': FieldValue.serverTimestamp(),
        });
      }

      return null;
    } on FirebaseAuthException catch (e) {
      print('❌ Firebase Auth Exception: ${e.code}');
      print('❌ Firebase Auth Message: ${e.message}');

      switch (e.code) {
        case 'account-exists-with-different-credential':
          return 'An account already exists with the same email address but different sign-in credentials.';
        case 'invalid-credential':
          return 'The credential is malformed or has expired.';
        case 'operation-not-allowed':
          return 'Google Sign-In is not enabled. Please enable it in the Firebase Console.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
          return 'Wrong password.';
        case 'invalid-verification-code':
          return 'The verification code is invalid.';
        case 'invalid-verification-id':
          return 'The verification ID is invalid.';
        default:
          return 'Firebase authentication error: ${e.code}';
      }
    } catch (e) {
      print('❌ Unexpected error: $e');
      print('📋 Stack trace: ${e.toString()}');
      return 'An unexpected error occurred: ${e.toString()}';
    }
  }
// ========== ADDRESS METHODS ==========

  Future<void> saveUserAddress(ShippingAddress address) async {
    try {
      await _firestore
          .collection('shipping_addresses') // Changed from 'user_addresses'
          .doc(address.id)
          .set(address.toMap());
    } catch (e) {
      print('❌ Error saving address: $e');
      rethrow;
    }
  }

  Future<List<ShippingAddress>> getUserAddresses(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('shipping_addresses') // Changed from 'user_addresses'
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs.map((doc) {
        return ShippingAddress.fromMap({...doc.data(), 'id': doc.id});
      }).toList();
    } catch (e) {
      print('❌ Error getting addresses: $e');
      return [];
    }
  }

  Future<void> deleteUserAddress(String addressId) async {
    try {
      await _firestore
          .collection('shipping_addresses') // Changed from 'user_addresses'
          .doc(addressId)
          .delete();
    } catch (e) {
      print('❌ Error deleting address: $e');
      rethrow;
    }
  }

  Future<void> clearUserCart(String userId) async {
    try {
      final cart = Cart(
        userId: userId,
        items: [],
        lastUpdated: DateTime.now(),
      );
      await _firestore.collection('carts').doc(userId).set(cart.toMap());
    } catch (e) {
      print('❌ Error clearing cart: $e');
      rethrow;
    }
  }

  // ========== SIGN OUT METHOD ==========
  Future<void> logout() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
      print('✅ User signed out from Google and Firebase');
    } catch (e) {
      print('❌ Error during sign out: $e');
      rethrow;
    }
  }

  // ========== PRODUCT METHODS ==========

  Stream<List<Product>> getProducts() {
    try {
      return _firestore
          .collection('products')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        print('📦 Firestore snapshot received: ${snapshot.docs.length} docs');

        return snapshot.docs.map((doc) {
          try {
            final product = Product.fromMap(
              {...doc.data(), 'id': doc.id},
              id: doc.id,
            );
            print('✅ Parsed product: ${product.name} (ID: ${product.id})');
            return product;
          } catch (e) {
            print('❌ Error parsing product ${doc.id}: $e');
            print('Raw data: ${doc.data()}');

            return Product(
              id: doc.id,
              supplierId: 'error',
              name: 'Error Product',
              description: 'Failed to load product details',
              category: 'Error',
              unitPrice: 0.0,
              stockQty: 0,
              imageUrl: '',
              discount: 0,
              isAvailable: false,
            );
          }
        }).toList();
      });
    } catch (e) {
      print('❌ FirestoreService.getProducts() error: $e');
      return Stream.value([]);
    }
  }

  // Get products by category
  Stream<List<Product>> getProductsByCategory(String category) {
    return _firestore
        .collection('products')
        .where('category', isEqualTo: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                Product.fromMap({...doc.data(), 'id': doc.id}, id: doc.id))
            .toList());
  }

  // Get single product
  Future<Product?> getProduct(String productId) async {
    try {
      final doc = await _firestore.collection('products').doc(productId).get();
      if (doc.exists) {
        return Product.fromMap({...doc.data()!, 'id': doc.id}, id: doc.id);
      }
      print('⚠️ Product $productId not found');
      return null;
    } catch (e) {
      print('❌ Error getting product $productId: $e');
      return null;
    }
  }

  // Add new product
  Future<void> addProduct(Product product) async {
    try {
      print('➕ Adding product: ${product.name}');

      final productData = product.toMap();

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

  // ========== USER METHODS ==========

  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.data();
    } catch (e) {
      print('❌ Error getting user data: $e');
      return null;
    }
  }

  Future<void> updateUserData(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(userId).update(data);
    } catch (e) {
      print('❌ Error updating user data: $e');
      rethrow;
    }
  }

  // ========== CART METHODS ==========

  Future<Cart?> getUserCart(String userId) async {
    try {
      final doc = await _firestore.collection('carts').doc(userId).get();
      if (doc.exists && doc.data() != null) {
        return Cart.fromMap({'userId': userId, ...doc.data()!});
      }
      return null;
    } catch (e) {
      print('❌ Error getting user cart: $e');
      return null;
    }
  }

  Future<void> updateUserCart(Cart cart) async {
    try {
      await _firestore.collection('carts').doc(cart.userId).set(cart.toMap());
    } catch (e) {
      print('❌ Error updating user cart: $e');
      rethrow;
    }
  }

  // ========== ORDER METHODS ==========

  Future<void> createOrder(order_model.Order order) async {
    try {
      await _firestore.collection('orders').doc(order.id).set(order.toMap());
    } catch (e) {
      print('❌ Error creating order: $e');
      rethrow;
    }
  }

  Stream<List<order_model.Order>> getUserOrders(String userId) {
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                order_model.Order.fromMap({...doc.data(), 'id': doc.id}))
            .toList());
  }

  Stream<List<order_model.Order>> getAllOrders() {
    return _firestore
        .collection('orders')
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                order_model.Order.fromMap({...doc.data(), 'id': doc.id}))
            .toList());
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ Error updating order status: $e');
      rethrow;
    }
  }

  // ========== MESSAGE METHODS ==========

  Future<void> sendMessage(Message message) async {
    try {
      await _firestore
          .collection('messages')
          .doc(message.id)
          .set(message.toMap());
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  Stream<List<Message>> getMessages(String userId) {
    return _firestore
        .collection('messages')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Message.fromMap({...doc.data(), 'id': doc.id}))
            .toList());
  }

  Stream<List<Message>> getAllMessages() {
    return _firestore
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Message.fromMap({...doc.data(), 'id': doc.id}))
            .toList());
  }

  // ========== UTILITY METHODS ==========

  Future<void> initializeTestData() async {
    try {
      print('🔄 Initializing test data...');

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
        ];

        for (var product in testProducts) {
          await addProduct(product);
        }

        print('✅ Test products created successfully');
      } else {
        print('📊 Existing products found: ${productsSnapshot.docs.length}');
      }
    } catch (e) {
      print('❌ Error initializing test data: $e');
    }
  }

  // List of admin emails
  final List<String> _adminEmails = [
    'admin@agriconnect.com',
    'admin@gmail.com',
    'administrator@agriconnect.com',
  ];

  // Check if email belongs to admin
  bool isAdminEmail(String email) {
    final lowerEmail = email.toLowerCase();
    return _adminEmails
        .any((adminEmail) => adminEmail.toLowerCase() == lowerEmail);
  }

  // Get current user's admin status
  bool get isAdmin {
    final email = _auth.currentUser?.email?.toLowerCase() ?? '';
    return isAdminEmail(email);
  }

  // Get current user data with admin check
  Future<Map<String, dynamic>?> getCurrentUserData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data();
        return {
          ...data!,
          'isAdmin': isAdminEmail(user.email ?? ''),
          'uid': user.uid,
          'email': user.email,
        };
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // REGISTER USER
  Future<String?> registerUser({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    String address = '',
  }) async {
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      bool isAdminUser = isAdminEmail(email);

      await _firestore.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'email': email,
        'fullName': fullName,
        'phone': phone,
        'address': address,
        'isAdmin': isAdminUser,
        'userType': isAdminUser ? 'admin' : 'customer',
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
        'authProvider': 'email',
      }, SetOptions(merge: true));

      // Create an empty cart for the new user
      await createUserCart(cred.user!.uid);

      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // LOGIN USER
  Future<String?> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);

      // Create or update user document after login
      await _createUserDocumentIfNotExists(_auth.currentUser!);

      if (_auth.currentUser != null) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
          'lastLogin': FieldValue.serverTimestamp(),
          'authProvider': 'email',
        });
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // GET CURRENT USER
  User? get currentUser => _auth.currentUser;

  // Create user document if it doesn't exist
  Future<void> _createUserDocumentIfNotExists(User user) async {
    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'fullName': user.displayName ?? 'User',
          'phone': user.phoneNumber ?? '',
          'address': '',
          'isAdmin': isAdminEmail(user.email ?? ''),
          'userType': isAdminEmail(user.email ?? '') ? 'admin' : 'customer',
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
          'authProvider': 'email',
        }, SetOptions(merge: true));

        // Create an empty cart for the new user
        await createUserCart(user.uid);
      } else {
        await _firestore.collection('users').doc(user.uid).update({
          'lastLogin': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error creating/updating user document: $e');
    }
  }
}
