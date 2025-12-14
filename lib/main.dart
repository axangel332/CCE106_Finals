// lib/main.dart
import 'package:agriculture_test/providers/checkout_provider.dart';
import 'package:agriculture_test/screens/checkout_screen.dart';
import 'package:agriculture_test/screens/home_screen1.dart';
import 'package:agriculture_test/screens/landing_screen.dart';
import 'package:agriculture_test/screens/admin_dashboard.dart';
import 'package:agriculture_test/screens/address_form_screen.dart';
import 'package:agriculture_test/screens/order_confirmation_screen.dart';
import 'package:agriculture_test/services/auth/login_screen.dart';
import 'package:agriculture_test/services/auth/register_screen.dart';
import 'package:agriculture_test/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

// Providers
import 'providers/cart_provider.dart';

// Screens
import 'screens/cart_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/orders_screen.dart'; // Add this import

// Services
import 'services/auth_services.dart';
import 'services/firestore_service.dart';
import 'services/cloudinary_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AgricultureApp());
}

class AgricultureApp extends StatelessWidget {
  const AgricultureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => CheckoutProvider()),
        Provider(create: (_) => FirestoreService()),
        Provider(create: (_) => CloudinaryService()),
        Provider(create: (_) => ChatService()),
      ],
      child: MaterialApp(
        title: 'AgriConnect',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.green,
          useMaterial3: true,
        ),
        home: const AuthGuard(),
        routes: {
          '/home': (context) => const HomeScreen(),
          '/landing': (context) => const LandingScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/cart': (context) => const CartScreen(),
          '/chat': (context) => const ChatScreen(),
          '/admin': (context) => const AdminDashboard(),
          '/checkout': (context) => const CheckoutScreen(),
          '/address-form': (context) => const AddressFormScreen(),
          '/orders': (context) => const OrdersScreen(), // Add this route
          // Order confirmation route with arguments
          '/order-confirmation': (context) {
            final args = ModalRoute.of(context)?.settings.arguments
                as Map<String, dynamic>?;
            return OrderConfirmationScreen(
              orderId: args?['orderId'] ?? 'N/A',
            );
          },
        },
      ),
    );
  }
}

// Auth guard to prevent unauthorized access
class AuthGuard extends StatelessWidget {
  const AuthGuard({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;
          final email = user.email?.toLowerCase() ?? '';

          // Initialize cart provider with auth service
          WidgetsBinding.instance.addPostFrameCallback((_) {
            cartProvider.setAuthService(authService);
            cartProvider.loadCurrentUserCart();
          });

          // Check if user is admin
          if (authService.isAdminEmail(email)) {
            return const AdminDashboard();
          } else {
            return const HomeScreen();
          }
        }

        // No user logged in - clear cart
        WidgetsBinding.instance.addPostFrameCallback((_) {
          cartProvider.clearCartData();
        });
        return const LandingScreen();
      },
    );
  }
}

// Splash Screen
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green[700],
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.agriculture,
                size: 60,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: 20),
            const Text(
              'AgriConnect',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
