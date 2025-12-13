// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:agriculture_test/screens/address_form_screen.dart';
import 'package:agriculture_test/screens/deepseek_ai_screen.dart';
import 'package:agriculture_test/screens/orders_screen.dart';
import 'package:agriculture_test/services/product_card.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../screens/admin_dashboard.dart';
import '../screens/cart_screen.dart';
import '../screens/chat_screen.dart';
import '../services/auth_services.dart';
import '../services/chat_service.dart';
import '../services/firestore_service.dart';
import '../services/auth/login_screen.dart';
import '../services/auth/register_screen.dart';
import '../providers/cart_provider.dart';
import '../models/product_model.dart';
import '../models/message_model.dart';
import '../models/cart_model.dart'; // Add this for CartItem

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  late ChatService _chatService;
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  List<String> _categories = [
    'All',
    'Vegetables',
    'Fruits',
    'Grains & Cereals',
    'Dairy Products',
    'Poultry & Eggs',
    'Meat & Fish',
    'Herbs & Spices',
    'Organic Products',
    'Seeds & Seedlings',
    'Fertilizers',
    'Farming Tools',
    'Processed Foods'
  ];
  int _currentIndex = 0;

  // Search related variables
  String _searchQuery = '';
  Timer? _searchDebounce;
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _chatService = ChatService();
    _loadProducts();
    _setupSearchListener();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _setupSearchListener() {
    _searchController.addListener(() {
      if (_searchDebounce?.isActive ?? false) _searchDebounce?.cancel();

      _searchDebounce = Timer(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _searchQuery = _searchController.text;
            _applyFilters();
          });
        }
      });
    });
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _firestoreService.getProducts().listen((products) {
        if (mounted) {
          setState(() {
            _allProducts = products;
            _updateCategoriesList(); // Update categories from products
            _applyFilters();
            _isLoading = false;
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ==============================================
  // CATEGORY AND SEARCH FUNCTIONS
  // ==============================================

  // Function to handle category selection
  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
      _applyFilters();
    });
  }

  // Function to handle search
  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      _applyFilters();
    });
  }

  // Function to clear all filters
  void _clearAllFilters() {
    setState(() {
      _selectedCategory = 'All';
      _searchQuery = '';
      _searchController.clear();
      _applyFilters();
    });
  }

  // Function to apply multiple filters at once
  void _applyMultipleFilters({
    String? category,
    String? searchQuery,
    double? minPrice,
    double? maxPrice,
    bool? inStockOnly,
  }) {
    setState(() {
      if (category != null) _selectedCategory = category;
      if (searchQuery != null) {
        _searchQuery = searchQuery;
        _searchController.text = searchQuery;
      }
      _applyFilters();
    });
  }

  // Main filter function
  void _applyFilters() {
    if (_allProducts.isEmpty) {
      setState(() {
        _filteredProducts = [];
      });
      return;
    }

    List<Product> filtered = List.from(_allProducts);

    // Apply search filter if query exists
    if (_searchQuery.isNotEmpty) {
      filtered = _applySearchFilter(filtered, _searchQuery);
    }

    // Apply category filter if not 'All'
    if (_selectedCategory != 'All') {
      filtered = _applyCategoryFilter(filtered, _selectedCategory);
    }

    // Sort by relevance
    filtered = _sortProducts(filtered);

    setState(() {
      _filteredProducts = filtered;
    });
  }

  // Separate function for search filtering
  List<Product> _applySearchFilter(List<Product> products, String query) {
    final lowercaseQuery = query.toLowerCase().trim();

    return products.where((product) {
      final nameMatch = product.name.toLowerCase().contains(lowercaseQuery);
      final descMatch =
          product.description.toLowerCase().contains(lowercaseQuery);
      final categoryMatch =
          product.category.toLowerCase().contains(lowercaseQuery);

      // Weighted search - name is most important, then category, then description
      if (nameMatch) return true;
      if (categoryMatch) return true;
      return descMatch;
    }).toList();
  }

  // Separate function for category filtering
  List<Product> _applyCategoryFilter(List<Product> products, String category) {
    return products.where((product) => product.category == category).toList();
  }

  // Function to sort products based on relevance
  List<Product> _sortProducts(List<Product> products) {
    if (_searchQuery.isEmpty) {
      // If no search, sort by name
      products.sort((a, b) => a.name.compareTo(b.name));
      return products;
    }

    // If there's a search query, sort by relevance
    final lowercaseQuery = _searchQuery.toLowerCase();
    products.sort((a, b) {
      // Calculate relevance score for each product
      final aScore = _calculateRelevanceScore(a, lowercaseQuery);
      final bScore = _calculateRelevanceScore(b, lowercaseQuery);

      // Sort by descending relevance score
      return bScore.compareTo(aScore);
    });

    return products;
  }

  // Calculate relevance score for search
  int _calculateRelevanceScore(Product product, String query) {
    int score = 0;

    // Name matches get highest score
    if (product.name.toLowerCase().contains(query)) {
      score += 10;
      // Exact match at start of name gets bonus
      if (product.name.toLowerCase().startsWith(query)) {
        score += 5;
      }
    }

    // Category matches get medium score
    if (product.category.toLowerCase().contains(query)) {
      score += 5;
    }

    // Description matches get lower score
    if (product.description.toLowerCase().contains(query)) {
      score += 1;
    }

    // In-stock products get slight priority
    if (product.stockQty > 0) {
      score += 1;
    }

    return score;
  }

  // Function to get unique categories from products
  List<String> _getUniqueCategories() {
    final categories = _allProducts.map((p) => p.category).toSet().toList();
    categories.sort();
    return ['All', ...categories];
  }

  // Function to update categories list when products change
  void _updateCategoriesList() {
    final uniqueCategories = _getUniqueCategories();

    // Only update if categories have changed
    if (uniqueCategories.length != _categories.length ||
        !_listEquals(uniqueCategories, _categories)) {
      setState(() {
        _categories.clear();
        _categories.addAll(uniqueCategories);
      });
    }
  }

  // Helper function to compare lists
  bool _listEquals(List<String> list1, List<String> list2) {
    if (list1.length != list2.length) return false;
    for (int i = 0; i < list1.length; i++) {
      if (list1[i] != list2[i]) return false;
    }
    return true;
  }

  // Function to get filtered products for external use
  List<Product> getFilteredProducts() {
    return List.from(_filteredProducts);
  }

  // Function to get active filter summary
  Map<String, dynamic> getActiveFilters() {
    return {
      'category': _selectedCategory,
      'searchQuery': _searchQuery,
      'totalProducts': _filteredProducts.length,
    };
  }

  // ==============================================
  // WIDGET BUILDING METHODS
  // ==============================================

  // Filter summary widget
  Widget _buildFilterSummary() {
    if (_searchQuery.isEmpty && _selectedCategory == 'All') {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              children: [
                if (_searchQuery.isNotEmpty)
                  Chip(
                    label: Text('Search: "$_searchQuery"'),
                    backgroundColor: Colors.blue[50],
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      setState(() {
                        _searchQuery = '';
                        _searchController.clear();
                        _applyFilters();
                      });
                    },
                  ),
                if (_selectedCategory != 'All')
                  Chip(
                    label: Text('Category: $_selectedCategory'),
                    backgroundColor: Colors.green[50],
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      _onCategorySelected('All');
                    },
                  ),
              ],
            ),
          ),
          if (_searchQuery.isNotEmpty || _selectedCategory != 'All')
            TextButton(
              onPressed: _clearAllFilters,
              child: const Text('Clear all'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final cartProvider = Provider.of<CartProvider>(context);
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(context, user, cartProvider, authService),
      body: _buildBody(context, user, authService),
      bottomNavigationBar: _buildBottomNavigationBar(),
      floatingActionButton:
          _buildFloatingActionButton(context, user, authService),
    );
  }

  // Navigate to chat screen
  void _navigateToChat(BuildContext context, AuthService authService) {
    if (authService.isAdmin) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChatScreen()),
      );
    }
  }

  // AppBar with chat notifications
  AppBar _buildAppBar(
    BuildContext context,
    User? user,
    CartProvider cartProvider,
    AuthService authService,
  ) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 2,
      title: Row(
        children: [
          // Logo placeholder - replace with your logo
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.agriculture, color: Colors.white),
          ),
          const SizedBox(width: 8),
          const Text(
            "AgriConnect",
            style: TextStyle(
              color: Colors.green,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      actions: [
        if (user != null) ...[
          // Cart with badge
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined,
                    color: Colors.green),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  );
                },
              ),
              if (cartProvider.getTotalItems() > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      cartProvider.getTotalItems().toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),

          // Chat button with notification
          StreamBuilder<List<Message>>(
            stream: authService.isAdmin
                ? _chatService.getAllUserMessages()
                : _chatService.getUserMessages(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return IconButton(
                  icon: const Icon(Icons.message_outlined, color: Colors.green),
                  onPressed: () => _navigateToChat(context, authService),
                );
              }

              final messages = snapshot.data ?? [];
              int unreadCount;

              if (authService.isAdmin) {
                unreadCount =
                    messages.where((m) => !m.isAdmin && !m.isRead).length;
              } else {
                unreadCount =
                    messages.where((m) => m.isAdmin && !m.isRead).length;
              }

              return Stack(
                children: [
                  IconButton(
                    icon:
                        const Icon(Icons.message_outlined, color: Colors.green),
                    onPressed: () => _navigateToChat(context, authService),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints:
                            const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          unreadCount > 9 ? '9+' : unreadCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // Admin Dashboard button (only for admins)
          if (authService.isAdmin)
            IconButton(
              icon: const Icon(Icons.dashboard, color: Colors.green),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminDashboard()),
                );
              },
            ),

          // User menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.person, color: Colors.green),
            onSelected: (value) {
              if (value == 'logout') {
                FirebaseAuth.instance.signOut();
              } else if (value == 'chat') {
                _navigateToChat(context, authService);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    const Icon(Icons.person_outline, color: Colors.green),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hi, ${user.email?.split('@')[0] ?? 'User'}'),
                        Text(
                          authService.isAdmin ? 'Admin' : 'Customer',
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'chat',
                child: Row(
                  children: [
                    Icon(Icons.message, color: Colors.green),
                    SizedBox(width: 8),
                    Text('Messages'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          ),
        ] else ...[
          // Login/Register buttons for guests
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
            child: const Text(
              'Login',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: const Text(
                'Register',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ],
    );
  }

  // Body with different views
  Widget _buildBody(BuildContext context, User? user, AuthService authService) {
    if (user == null) {
      return _buildGuestView(context);
    } else {
      return IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeView(context, authService),
          _buildProductsView(),
          _buildChatView(context, authService),
          _buildProfileView(context, user, authService),
        ],
      );
    }
  }

  // Guest view
  Widget _buildGuestView(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Hero Section
          Container(
            height: 300,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade800, Colors.green.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: Colors.green[800],
                    child: const Opacity(
                      opacity: 0.2,
                      child: Icon(
                        Icons.agriculture,
                        size: 200,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Fresh From Farm\nto Your Table",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Discover the freshest agricultural products directly from local farmers. Join our community today!",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const RegisterScreen()),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.green,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Get Started',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen()),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Sign In',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Features Section
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text(
                  "Why Choose AgriConnect?",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _buildFeatureCard(
                      Icons.production_quantity_limits_sharp,
                      "Fresh Products",
                      "Direct from local farms",
                    ),
                    _buildFeatureCard(
                      Icons.verified,
                      "Quality Assured",
                      "Verified suppliers only",
                    ),
                    _buildFeatureCard(
                      Icons.local_shipping,
                      "Fast Delivery",
                      "Quick farm-to-table",
                    ),
                    _buildFeatureCard(
                      Icons.support,
                      "24/7 Support",
                      "Always here to help",
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Home view for logged-in users
  Widget _buildHomeView(BuildContext context, AuthService authService) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section with Chat Status
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade50, Colors.green.shade100],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Welcome back! 👋",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Discover fresh products and connect with farmers",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.green.shade600,
                  ),
                ),
                const SizedBox(height: 16),

                // Chat Status Card
                if (!authService.isAdmin)
                  StreamBuilder<List<Message>>(
                    stream: _chatService.getUserMessages(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                        final messages = snapshot.data!;
                        final recentMessage = messages.first;
                        final unreadCount = messages
                            .where((m) => m.isAdmin && !m.isRead)
                            .length;

                        return InkWell(
                          onTap: () => _navigateToChat(context, authService),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Colors.green,
                                  child: Icon(
                                    unreadCount > 0
                                        ? Icons.mark_email_unread
                                        : Icons.message,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        unreadCount > 0
                                            ? 'You have $unreadCount unread message${unreadCount > 1 ? 's' : ''}'
                                            : 'Recent message',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        recentMessage.message,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: Colors.green,
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return const SizedBox();
                    },
                  ),
              ],
            ),
          ),

          // Search Bar with Clear Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search, color: Colors.green),
                suffixIcon:
                    _searchQuery.isNotEmpty || _selectedCategory != 'All'
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: _clearAllFilters,
                          )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          // Filter Summary
          _buildFilterSummary(),

          // Categories
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: _selectedCategory == category,
                    onSelected: (selected) {
                      _onCategorySelected(selected ? category : 'All');
                    },
                    backgroundColor: Colors.grey[200],
                    selectedColor: Colors.green,
                    labelStyle: TextStyle(
                      color: _selectedCategory == category
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Featured Products
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Featured Products",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => setState(() => _currentIndex = 1),
                  child: const Text(
                    "View All",
                    style: TextStyle(color: Colors.green),
                  ),
                ),
              ],
            ),
          ),

          // Products Grid
          _buildFeaturedProducts(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildFeaturedProducts() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: Colors.green)),
      );
    }

    if (_filteredProducts.isEmpty) {
      return _buildEmptyState();
    }

    // Show only first 4 featured products
    final featuredProducts = _filteredProducts.take(10).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: _calculateAspectRatio(context),
      ),
      itemCount: featuredProducts.length,
      itemBuilder: (context, index) {
        final product = featuredProducts[index];
        return ProductCard(
          product: product,
          onPressed: () {
            final user = FirebaseAuth.instance.currentUser;
            final cartProvider =
                Provider.of<CartProvider>(context, listen: false);
            _showProductDetails(context, product, cartProvider, user);
          },
        );
      },
    );
  }

  Widget _buildProductsView() {
    return Column(
      children: [
        // Search and Filter
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search all products...',
                    prefixIcon: const Icon(Icons.search, color: Colors.green),
                    suffixIcon: _searchQuery.isNotEmpty ||
                            _selectedCategory != 'All'
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: _clearAllFilters,
                          )
                        : null,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.filter_list, color: Colors.green),
                onPressed: () {
                  // You can add advanced filter dialog here
                  _showAdvancedFilterDialog(context);
                },
              ),
            ],
          ),
        ),

        // Filter Summary
        _buildFilterSummary(),

        // Products List
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.green))
              : _filteredProducts.isEmpty
                  ? _buildEmptyState()
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: _calculateAspectRatio(context),
                      ),
                      itemCount: _filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = _filteredProducts[index];
                        final user = FirebaseAuth.instance.currentUser;
                        final cartProvider =
                            Provider.of<CartProvider>(context, listen: false);
                        return ProductCard(
                          product: product,
                          onPressed: () {
                            _showProductDetails(
                                context, product, cartProvider, user);
                          },
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // Advanced Filter Dialog
  void _showAdvancedFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Advanced Filters'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Category dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  items: _categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      _onCategorySelected(value);
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                // Clear filters button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      _clearAllFilters();
                      Navigator.pop(context);
                    },
                    child: const Text('Clear All Filters'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // Empty state widget
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No products found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try different keywords'
                : _selectedCategory != 'All'
                    ? 'No products in this category'
                    : 'Check back later for new products',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
          if (_searchQuery.isNotEmpty || _selectedCategory != 'All')
            TextButton(
              onPressed: _clearAllFilters,
              child: const Text('Clear filters'),
            ),
        ],
      ),
    );
  }

  // Aspect ratio calculation
  double _calculateAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 350) {
      return 0.65;
    } else if (screenWidth < 400) {
      return 0.7;
    } else if (screenWidth < 500) {
      return 0.75;
    } else if (screenWidth < 600) {
      return 0.8;
    } else {
      return 0.85;
    }
  }

  // Product Details Overlay
  void _showProductDetails(BuildContext context, Product product,
      CartProvider cartProvider, User? user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with close button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Product Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[800],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Product Image
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: Colors.grey[100],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: product.imageUrl.isNotEmpty
                      ? Image.network(
                          product.imageUrl,
                          fit: BoxFit.cover,
                        )
                      : Center(
                          child: Icon(
                            Icons.agriculture,
                            size: 60,
                            color: Colors.grey[400],
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // Product Name
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              // Price Row
              Row(
                children: [
                  Text(
                    '₱${(product.unitPrice * (1 - product.discount / 100)).toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                  if (product.discount > 0) ...[
                    const SizedBox(width: 10),
                    Text(
                      '₱${product.unitPrice.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${product.discount.toInt()}% OFF',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 15),

              // Stock and Category
              Row(
                children: [
                  // Stock
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: product.stockQty > 0
                          ? Colors.green[50]
                          : Colors.red[50],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          product.stockQty > 0
                              ? Icons.check_circle
                              : Icons.cancel,
                          size: 16,
                          color: product.stockQty > 0
                              ? Colors.green[700]
                              : Colors.red[700],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          product.stockQty > 0
                              ? 'In Stock: ${product.stockQty} units'
                              : 'Out of Stock',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: product.stockQty > 0
                                ? Colors.green[700]
                                : Colors.red[700],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Category
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.category,
                          size: 16,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          product.category,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Description Section
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              // Description Text
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    product.description.isNotEmpty
                        ? product.description
                        : 'No description available for this product.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Add to Cart Button (Full Width)
              if (user != null)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: product.stockQty > 0
                        ? () async {
                            try {
                              final cartItem = CartItem(
                                productId: product.id,
                                productName: product.name,
                                price: product.unitPrice,
                                imageUrl: product.imageUrl,
                                quantity: 1,
                              );

                              await cartProvider.addToCart(user.uid, cartItem);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text('Added ${product.name} to cart'),
                                  backgroundColor: Colors.green,
                                ),
                              );

                              Navigator.pop(context); // Close the overlay
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: product.stockQty > 0
                          ? Colors.green
                          : Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_cart, color: Colors.white),
                        const SizedBox(width: 10),
                        Text(
                          product.stockQty > 0
                              ? 'Add to Cart - ₱${(product.unitPrice * (1 - product.discount / 100)).toStringAsFixed(2)}'
                              : 'Out of Stock',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              if (user == null)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.login, color: Colors.white),
                        SizedBox(width: 10),
                        Text(
                          'Login to Add to Cart',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // Chat View
  Widget _buildChatView(BuildContext context, AuthService authService) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.message,
            size: 64,
            color: Colors.green,
          ),
          const SizedBox(height: 16),
          Text(
            authService.isAdmin ? "Admin Support" : "Customer Support",
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            authService.isAdmin
                ? "Manage customer messages and inquiries"
                : "Get help with your orders and inquiries",
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => _navigateToChat(context, authService),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              authService.isAdmin ? "Open Admin Dashboard" : "Start Chat",
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // Profile View
  Widget _buildProfileView(
    BuildContext context,
    User user,
    AuthService authService,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.green,
                    radius: 30,
                    child: Text(
                      user.email?.substring(0, 1).toUpperCase() ?? 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.email ?? 'No email',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Member since ${user.metadata.creationTime?.year ?? '2024'}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: authService.isAdmin
                                ? Colors.orange[100]
                                : Colors.blue[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            authService.isAdmin ? 'Admin' : 'Customer',
                            style: TextStyle(
                              color: authService.isAdmin
                                  ? Colors.orange[800]
                                  : Colors.blue[800],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          const Text(
            "Account",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Card(
            child: Column(
              children: [
                _buildProfileItem(Icons.shopping_bag, "My Orders", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OrdersScreen()),
                  );
                }),
                _buildProfileItem(Icons.location_on, "Addresses", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AddressFormScreen()),
                  );
                }),
                _buildProfileItem(Icons.payment, "Payment Methods", () {}),
                _buildProfileItem(Icons.message, "Messages",
                    () => _navigateToChat(context, authService)),
                _buildProfileItem(Icons.help, "Help & Support", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OfflineAIScreen()),
                  );
                }),
                _buildProfileItem(
                  Icons.logout,
                  "Logout",
                  () => FirebaseAuth.instance.signOut(),
                  isLogout: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Profile Menu Item
  Widget _buildProfileItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isLogout = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isLogout ? Colors.red : Colors.green,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isLogout ? Colors.red : Colors.black,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  // Feature Card for Guest View
  Widget _buildFeatureCard(IconData icon, String title, String subtitle) {
    return Card(
      elevation: 2,
      child: SizedBox(
        height: 150,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.green),
              const SizedBox(height: 13),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Bottom Navigation Bar
  BottomNavigationBar _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (index) => setState(() => _currentIndex = index),
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.green,
      unselectedItemColor: Colors.grey,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.store),
          label: 'Products',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.chat),
          label: 'Support',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  // Floating Action Button
  Widget? _buildFloatingActionButton(
    BuildContext context,
    User? user,
    AuthService authService,
  ) {
    if (user == null || authService.isAdmin) return null;

    return FloatingActionButton(
      backgroundColor: Colors.green,
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChatScreen()),
      ),
      child: StreamBuilder<List<Message>>(
        stream: _chatService.getUserMessages(),
        builder: (context, snapshot) {
          final hasUnread = snapshot.hasData
              ? snapshot.data!.where((m) => m.isAdmin && !m.isRead).isNotEmpty
              : false;

          return Stack(
            children: [
              const Icon(Icons.message, color: Colors.white),
              if (hasUnread)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 12, minHeight: 12),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
