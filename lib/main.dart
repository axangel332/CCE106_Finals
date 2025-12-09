import 'package:agriculture_test/screens/home_screen1.dart';
import 'package:agriculture_test/screens/landing_screen.dart';
import 'package:agriculture_test/screens/admin_dashboard.dart';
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
        ChangeNotifierProvider(create: (_) => CartProvider()),
        Provider(create: (_) => AuthService()),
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
        home:
            const AuthGuard(), // Use auth guard instead of direct StreamBuilder
        routes: {
          '/home': (context) => const HomeScreen(),
          '/landing': (context) => const LandingScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/cart': (context) => const CartScreen(),
          '/chat': (context) => const ChatScreen(),
          '/admin': (context) => const AdminDashboard(),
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

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;
          final email = user.email?.toLowerCase() ?? '';

          // Check if user is admin
          if (authService.isAdminEmail(email)) {
            return const AdminDashboard(); // Admin goes to admin dashboard
          } else {
            return const HomeScreen(); // Regular user goes to home
          }
        }

        // No user logged in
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
            Image.asset('assets/logo.png', height: 100),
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
