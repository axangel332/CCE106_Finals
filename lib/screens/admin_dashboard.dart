import 'dart:async';
import 'dart:developer' as developer; // Add this import

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../models/product_model.dart';
import '../models/message_model.dart';
import '../services/firestore_service.dart';
import '../services/cloudinary_service.dart';
import '../services/auth_services.dart';
import '../services/chat_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirestoreService _firestoreService = FirestoreService();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  late ChatService _chatService;
  final _formKey = GlobalKey<FormState>();

  // Product form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();

  // Predefined categories for your agricultural products
  final List<String> _categories = [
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

  String? _selectedCategory;
  String? _imageUrl;
  bool _isLoading = false;
  bool _isUploadingImage = false;

  // Chat state (UPDATED)
  List<Map<String, dynamic>> _chatUsers = [];
  List<Message> _selectedUserMessages = [];
  String? _selectedUserId;
  String? _selectedUserName;
  bool _isChatsLoading = false;
  bool _isMessagesLoading = false;
  final TextEditingController _replyController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  // Stream subscriptions
  StreamSubscription? _chatUsersSubscription;
  StreamSubscription? _conversationSubscription;

  // Current user
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // Get user's display name
  String get _userDisplayName {
    if (_currentUser?.displayName != null &&
        _currentUser!.displayName!.isNotEmpty) {
      return _currentUser.displayName!;
    } else if (_currentUser?.email != null) {
      return _currentUser!.email!.split('@')[0];
    }
    return 'Admin';
  }

  @override
  void initState() {
    super.initState();
    _chatService = ChatService();
    _loadChatUsers(); // UPDATED: Load chat users instead of dummy messages
  }

  // UPDATED: Load chat users from Firestore
  Future<void> _loadChatUsers() async {
    if (!mounted) return;

    setState(() => _isChatsLoading = true);
    try {
      // Cancel any existing subscription
      _chatUsersSubscription?.cancel();

      _chatUsersSubscription = _chatService.getChatUsers().listen((users) {
        if (!mounted) return;

        setState(() {
          _chatUsers = users;
          _isChatsLoading = false;
        });
      }, onError: (error) {
        if (!mounted) return;

        setState(() => _isChatsLoading = false);
        developer.log('Error loading chat users',
            error: error); // Fixed: Use developer.log
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isChatsLoading = false);
      developer.log('Error loading chat users',
          error: e); // Fixed: Use developer.log
    }
  }

  // UPDATED: Load messages for specific user
  Future<void> _loadUserMessages(String userId, String userName) async {
    if (!mounted) return;

    setState(() {
      _selectedUserId = userId;
      _selectedUserName = userName;
      _isMessagesLoading = true;
      _selectedUserMessages.clear();
    });

    try {
      // Cancel any existing subscription
      _conversationSubscription?.cancel();

      // Mark messages as read first
      await _chatService.markUserMessagesAsRead(userId);

      // Load messages
      _conversationSubscription =
          _chatService.getConversation(userId).listen((messages) {
        if (!mounted) return;

        setState(() {
          _selectedUserMessages = messages;
          _isMessagesLoading = false;
        });

        // Scroll to bottom
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_chatScrollController.hasClients && mounted) {
            _chatScrollController.animateTo(
              _chatScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }, onError: (error) {
        if (!mounted) return;

        setState(() => _isMessagesLoading = false);
        developer.log('Error loading user messages',
            error: error); // Fixed: Use developer.log
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isMessagesLoading = false);
      developer.log('Error loading user messages',
          error: e); // Fixed: Use developer.log
    }
  }

  // UPDATED: Send reply to user
  Future<void> _sendReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty || _selectedUserId == null || _selectedUserName == null) {
      return;
    }

    try {
      await _chatService.sendAdminReply(
        userId: _selectedUserId!,
        userName: _selectedUserName!,
        message: text,
      );

      _replyController.clear();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send reply: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Admin Dashboard',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Welcome, $_userDisplayName',
                style: const TextStyle(
                    fontSize: 12, color: Color.fromARGB(211, 21, 255, 0)),
              ),
            ],
          ),
          backgroundColor: const Color.fromARGB(255, 255, 255, 255),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.add), text: 'Add Product'),
              Tab(icon: Icon(Icons.list), text: 'Products'),
              Tab(icon: Icon(Icons.chat), text: 'Messages'),
            ],
            indicatorColor: Color.fromARGB(255, 21, 255, 0),
            labelColor: Color.fromARGB(255, 0, 255, 0),
            unselectedLabelColor: Color.fromARGB(179, 0, 255, 55),
          ),
          actions: [
            // Refresh button
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                if (!mounted) return;
                setState(() {});
                _loadChatUsers();
              },
              tooltip: 'Refresh Data',
            ),
            // Logout button
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                authService.logout();
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              tooltip: 'Logout',
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _buildAddProductTab(),
            _buildProductsTab(),
            _buildMessagesTab(), // UPDATED: New messages tab
          ],
        ),
      ),
    );
  }

  Widget _buildAddProductTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            // Product Image Upload Section
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.image, color: Colors.green),
                        SizedBox(width: 8),
                        Text(
                          'Product Image',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _pickAndUploadImage,
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          border: Border.all(
                            color: _imageUrl == null
                                ? Colors.grey[300]!
                                : Colors.green,
                            width: _imageUrl == null ? 1 : 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _isUploadingImage
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 16),
                                  Text('Uploading image...'),
                                ],
                              )
                            : _imageUrl == null
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate,
                                        size: 48,
                                        color: Colors.grey[400],
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Tap to upload product image',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Recommended: 400x300 px',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  )
                                : ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Stack(
                                      children: [
                                        Image.network(
                                          _imageUrl!,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          height: double.infinity,
                                        ),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              color: Colors.black54,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Product Details Form
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.description, color: Colors.green),
                        SizedBox(width: 8),
                        Text(
                          'Product Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Product Name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Product Name *',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.shopping_bag),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter product name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Category Dropdown
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Category *',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.category),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCategory,
                          isExpanded: true,
                          hint: const Text('Select a category'),
                          items: _categories.map((category) {
                            return DropdownMenuItem<String>(
                              value: category,
                              child: Text(category),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (!mounted) return;
                            setState(() {
                              _selectedCategory = value;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Price and Stock Row
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            decoration: InputDecoration(
                              labelText: 'Price (\$) *',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: const Icon(Icons.attach_money),
                              filled: true,
                              fillColor: Colors.grey[50],
                            ),
                            keyboardType:
                                TextInputType.numberWithOptions(decimal: true),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter price';
                              }
                              if (double.tryParse(value) == null) {
                                return 'Please enter valid price';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _stockController,
                            decoration: InputDecoration(
                              labelText: 'Stock Quantity *',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: const Icon(Icons.inventory),
                              filled: true,
                              fillColor: Colors.grey[50],
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter stock quantity';
                              }
                              if (int.tryParse(value) == null) {
                                return 'Please enter valid quantity';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      decoration: InputDecoration(
                        labelText: 'Description *',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.description),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      maxLines: 4,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter product description';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _addProduct,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green[700],
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 3,
                              ),
                              icon: const Icon(Icons.add_circle,
                                  color: Colors.white),
                              label: const Text(
                                'ADD PRODUCT',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),

                    // Quick Fill Button (for testing)
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (!mounted) return;

                          setState(() {
                            _imageUrl =
                                'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400&h=300&fit=crop';
                            _nameController.text = 'Fresh Organic Tomatoes';
                            _descriptionController.text =
                                'Locally grown organic tomatoes, rich in flavor and nutrients. Perfect for salads, sauces, and fresh consumption.';
                            _priceController.text = '2.99';
                            _stockController.text = '50';
                            _selectedCategory = 'Vegetables';
                          });
                        },
                        icon: const Icon(Icons.auto_fix_high, size: 18),
                        label: const Text('Fill with Sample Data'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          side: const BorderSide(color: Colors.blue),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsTab() {
    return Column(
      children: [
        // Statistics Card
        Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatCard(Icons.inventory, 'Total Products', '24'),
                  _buildStatCard(Icons.attach_money, 'Revenue', '\$1,234'),
                  _buildStatCard(Icons.trending_up, 'Growth', '+12%'),
                ],
              ),
            ),
          ),
        ),

        // Products List
        Expanded(
          child: StreamBuilder<List<Product>>(
            stream: _firestoreService.getProducts(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Loading products...'),
                    ],
                  ),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, color: Colors.red, size: 50),
                      const SizedBox(height: 16),
                      const Text(
                        'Failed to load products',
                        style: TextStyle(fontSize: 16, color: Colors.red),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (!mounted) return;
                          setState(() {});
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final products = snapshot.data ?? [];

              if (products.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text(
                        'No products available',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Add your first product to get started',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          DefaultTabController.of(context).animateTo(0);
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Product'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  return _buildProductCard(product);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // UPDATED MESSAGES TAB ONLY:
  Widget _buildMessagesTab() {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green[50],
            border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
          ),
          child: Row(
            children: [
              const Icon(Icons.chat, color: Colors.green),
              const SizedBox(width: 8),
              const Text(
                'Customer Messages',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const Spacer(),
              FutureBuilder<int>(
                future: _chatService.getAdminUnreadCount(),
                builder: (context, snapshot) {
                  final unreadCount = snapshot.data ?? 0;
                  if (unreadCount > 0) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadChatUsers,
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),

        // Main content
        Expanded(
          child: _selectedUserId == null
              ? _buildChatUsersList()
              : _buildChatConversation(),
        ),
      ],
    );
  }

  Widget _buildChatUsersList() {
    if (_isChatsLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_chatUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text(
              'No customer messages',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Customer messages will appear here',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _chatUsers.length,
      itemBuilder: (context, index) {
        final user = _chatUsers[index];
        return _buildChatUserCard(user);
      },
    );
  }

  Widget _buildChatUserCard(Map<String, dynamic> user) {
    final unreadCount = user['unreadCount'] as int? ?? 0;
    final hasAdminReply = user['hasAdminReply'] as bool? ?? false;
    final lastMessage = user['lastMessage'] as String? ?? '';
    final lastMessageTime = user['lastMessageTime'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.all(4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Text(
            (user['userName'] as String).isNotEmpty
                ? (user['userName'] as String)[0].toUpperCase()
                : 'U',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                user['userName'] as String? ?? 'Unknown User',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (unreadCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  unreadCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                if (hasAdminReply)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Replied',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(lastMessageTime),
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
        onTap: () => _loadUserMessages(
          user['userId'] as String,
          user['userName'] as String,
        ),
      ),
    );
  }

  Widget _buildChatConversation() {
    return Column(
      children: [
        // Chat header
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (!mounted) return;

                  setState(() {
                    _selectedUserId = null;
                    _selectedUserName = null;
                    _selectedUserMessages.clear();
                    _replyController.clear();
                  });
                },
              ),
              CircleAvatar(
                backgroundColor: Colors.green,
                child: Text(
                  _selectedUserName != null && _selectedUserName!.isNotEmpty
                      ? _selectedUserName![0].toUpperCase()
                      : 'U',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedUserName ?? 'Customer',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const Text(
                      'Customer',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Messages
        Expanded(
          child: _isMessagesLoading
              ? const Center(child: CircularProgressIndicator())
              : _selectedUserMessages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat, size: 60, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text(
                            'No messages with this customer',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _selectedUserMessages.length,
                      itemBuilder: (context, index) {
                        final message = _selectedUserMessages[index];
                        return _buildMessageBubble(message);
                      },
                    ),
        ),

        // Reply input
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey[200]!)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _replyController,
                  decoration: InputDecoration(
                    hintText: 'Type your reply...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  maxLines: 1,
                  onSubmitted: (_) => _sendReply(),
                ),
              ),
              const SizedBox(width: 12),
              CircleAvatar(
                backgroundColor: Colors.green,
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _sendReply,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(Product product) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey[100],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: product.imageUrl.isNotEmpty
                ? Image.network(
                    product.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.image, color: Colors.grey);
                    },
                  )
                : const Icon(Icons.image, color: Colors.grey),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color:
                        product.isAvailable ? Colors.green[50] : Colors.red[50],
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: product.isAvailable
                          ? Colors.green[100]!
                          : Colors.red[100]!,
                    ),
                  ),
                  child: Text(
                    product.isAvailable ? 'In Stock' : 'Out of Stock',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: product.isAvailable
                          ? Colors.green[800]
                          : Colors.red[800],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.blue[100]!),
                  ),
                  child: Text(
                    product.category,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.blue[800],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.attach_money, size: 14, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  product.unitPrice.toStringAsFixed(2),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.inventory, size: 14, color: Colors.blue),
                const SizedBox(width: 4),
                Text(
                  '${product.stockQty} units',
                  style: const TextStyle(color: Colors.blue),
                ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _editProduct(product),
              tooltip: 'Edit Product',
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteProduct(product.id),
              tooltip: 'Delete Product',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    final isAdminMessage = message.isAdmin;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isAdminMessage ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isAdminMessage)
            CircleAvatar(
              backgroundColor: Colors.blue,
              radius: 16,
              child: Text(
                message.userName.isNotEmpty
                    ? message.userName[0].toUpperCase()
                    : 'U',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: isAdminMessage
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isAdminMessage)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 2),
                    child: Text(
                      message.userName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isAdminMessage ? Colors.green[100] : Colors.blue[50],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    message.message,
                    style: TextStyle(
                      color:
                          isAdminMessage ? Colors.green[900] : Colors.blue[900],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    mainAxisAlignment: isAdminMessage
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    children: [
                      Text(
                        _formatTime(message.timestamp.millisecondsSinceEpoch),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      if (message.isRead && !isAdminMessage)
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.check_circle,
                            size: 12,
                            color: Colors.green,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isAdminMessage)
            const CircleAvatar(
              backgroundColor: Colors.green,
              radius: 16,
              child: Text(
                'A',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard(IconData icon, String title, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.green, size: 30),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  // Format timestamp
  String _formatTime(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  void _pickAndUploadImage() async {
    final imageFile = await _cloudinaryService.pickImage();
    if (imageFile != null) {
      if (!mounted) return;

      setState(() {
        _isUploadingImage = true;
      });

      final imageUrl = await _cloudinaryService.uploadImage(imageFile);

      if (!mounted) return;

      setState(() {
        _isUploadingImage = false;
        _imageUrl = imageUrl;
      });

      if (imageUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload image'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image uploaded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _addProduct() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a category'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (!mounted) return;

      setState(() {
        _isLoading = true;
      });

      final product = Product(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        supplierId:
            'admin_${_currentUser?.uid ?? 'admin'}', // Auto-generated supplier ID
        name: _nameController.text,
        description: _descriptionController.text,
        category: _selectedCategory!,
        unitPrice: double.parse(_priceController.text),
        stockQty: int.parse(_stockController.text),
        imageUrl: _imageUrl ?? 'https://via.placeholder.com/400x300',
        discount: 0,
        isAvailable: true,
        createdAt: DateTime.now(),
      );

      try {
        await _firestoreService.addProduct(product);

        if (!mounted) return;

        // Reset form
        _formKey.currentState!.reset();
        setState(() {
          _imageUrl = null;
          _selectedCategory = null;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _editProduct(Product product) {
    // Pre-fill the form with product data for editing
    _nameController.text = product.name;
    _descriptionController.text = product.description;
    _priceController.text = product.unitPrice.toString();
    _stockController.text = product.stockQty.toString();
    _selectedCategory = product.category;
    _imageUrl = product.imageUrl;

    // Switch to the add product tab
    DefaultTabController.of(context).animateTo(0);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product data loaded for editing'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _deleteProduct(String productId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _firestoreService.deleteProduct(productId);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    // Cancel all stream subscriptions
    _chatUsersSubscription?.cancel();
    _conversationSubscription?.cancel();

    // Dispose all controllers
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _replyController.dispose();
    _chatScrollController.dispose();

    super.dispose();
  }
}
