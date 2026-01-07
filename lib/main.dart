import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api/api_client.dart';
import 'services/auth_service.dart';
import 'services/scanner_service.dart';
import 'services/admin_service.dart';
import 'services/user_service.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/events_screen.dart';
import 'screens/event_details_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/order_details_screen.dart';
import 'screens/users_screen.dart';
import 'screens/public_events_screen.dart';
import 'screens/public_event_details_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/my_tickets_screen.dart';
import 'screens/ticket_detail_screen.dart';
import 'screens/adopt_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/products_screen.dart';
import 'screens/gates_screen.dart';
import 'screens/event_gates_screen.dart';
import 'screens/featured_event_screen.dart';
import 'screens/about_us_screen.dart';
import 'screens/contact_us_screen.dart';
import 'screens/partners_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiClient = ApiClient();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService(apiClient)),
        ChangeNotifierProvider(create: (_) => ScannerService(apiClient)),
        ChangeNotifierProvider(create: (_) => AdminService(apiClient)),
        ChangeNotifierProvider(create: (_) => UserService(apiClient)),
      ],
      child: MaterialApp(
        title: 'Home Run with Pipita',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2563EB),
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.interTextTheme(),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
          ),
        ),
        home: const SplashScreen(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const HomeScreen(),
          '/scanner': (context) => const ScannerScreen(),
          '/dashboard': (context) => const DashboardScreen(),
          '/events': (context) => const EventsScreen(),
          '/orders': (context) => const OrdersScreen(),
          '/users': (context) => const UsersScreen(),
          '/browse-events': (context) => const PublicEventsScreen(),
          '/products': (context) => const ProductsScreen(),
          '/my-orders': (context) => const MyOrdersScreen(),
          '/my-tickets': (context) => const MyTicketsScreen(),
          '/forgot-password': (context) => const ForgotPasswordScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/gates': (context) => const GatesScreen(),
          '/featured': (context) => const FeaturedEventScreen(),
          '/about': (context) => const AboutUsScreen(),
          '/contact': (context) => const ContactUsScreen(),
          '/partners': (context) => const PartnersScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name?.startsWith('/events/') == true) {
            final eventId = settings.name!.split('/').last;
            return MaterialPageRoute(
              builder: (context) => EventDetailsScreen(eventId: eventId),
            );
          }
          if (settings.name?.startsWith('/orders/') == true) {
            final orderId = settings.name!.split('/').last;
            return MaterialPageRoute(
              builder: (context) => OrderDetailsScreen(orderId: orderId),
            );
          }
          if (settings.name?.startsWith('/browse-events/') == true) {
            final eventId = settings.name!.split('/').last;
            return MaterialPageRoute(
              builder: (context) => PublicEventDetailsScreen(eventId: eventId),
            );
          }
          if (settings.name?.startsWith('/checkout/') == true) {
            final eventId = settings.name!.split('/').last;
            return MaterialPageRoute(
              builder: (context) => CheckoutScreen(eventId: eventId),
            );
          }
          if (settings.name?.startsWith('/tickets/') == true) {
            final ticketId = settings.name!.split('/').last;
            return MaterialPageRoute(
              builder: (context) => TicketDetailScreen(ticketId: ticketId),
            );

          }
          if (settings.name?.startsWith('/adopt-ticket/') == true) {
            // Format: /adopt-ticket/eventId/tierId
            final parts = settings.name!.split('/');
            if (parts.length >= 4) {
              final eventId = parts[2];
              final tierId = parts[3];
              return MaterialPageRoute(
                builder: (context) => AdoptScreen(eventId: eventId, tierId: tierId),
              );
            }
          }
          if (settings.name?.startsWith('/event-gates/') == true) {
            final eventId = settings.name!.split('/').last;
            return MaterialPageRoute(
              builder: (context) => EventGatesScreen(eventId: eventId),
            );
          }
          return null;
        },
      ),
    );
  }
}
