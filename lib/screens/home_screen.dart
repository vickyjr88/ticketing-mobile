import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final isAdmin = authService.user?.role == 'ADMIN';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Run with Pipita'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.logout();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/browse-events');
              }
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              // Drawer Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withAlpha(50),
                      child: Text(
                        authService.user?.firstName[0].toUpperCase() ?? 'P',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      authService.user?.fullName ?? 'Pipita Tickets',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (authService.user?.email != null)
                      Text(
                        authService.user!.email,
                        style: TextStyle(
                          color: Colors.white.withAlpha(200),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),

              // Menu Items
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.home, color: Colors.blue),
                      title: const Text('Home'),
                      onTap: () => Navigator.pop(context),
                    ),
                    ListTile(
                      leading: const Icon(Icons.explore, color: Colors.indigo),
                      title: const Text('Browse Events'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/browse-events');
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.info_outline, color: Colors.blue),
                      title: const Text('About Us'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/about');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.mail_outline, color: Colors.green),
                      title: const Text('Contact Us'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/contact');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.handshake, color: Colors.purple),
                      title: const Text('Our Partners'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/partners');
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text('Logout'),
                      onTap: () async {
                        Navigator.pop(context);
                        await authService.logout();
                        if (context.mounted) {
                          Navigator.of(context).pushReplacementNamed('/browse-events');
                        }
                      },
                    ),
                  ],
                ),
              ),

              // Footer
              Container(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '© 2024 Pipita Tickets',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // User Info Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Text(
                          authService.user?.firstName[0].toUpperCase() ?? 'U',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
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
                              authService.user?.fullName ?? 'User',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              authService.user?.email ?? '',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                authService.user?.role ?? 'USER',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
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
              const SizedBox(height: 24),

              // Main Menu
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    // User features (available to all)
                    _buildMenuCard(
                      context,
                      icon: Icons.explore,
                      title: 'Browse Events',
                      subtitle: 'Find events',
                      color: Colors.indigo,
                      onTap: () => Navigator.pushNamed(context, '/browse-events'),
                    ),
                    _buildMenuCard(
                      context,
                      icon: Icons.store,
                      title: 'Shop Merch',
                      subtitle: 'Add-ons & Items',
                      color: Colors.redAccent,
                      onTap: () => Navigator.pushNamed(context, '/products'),
                    ),
                    _buildMenuCard(
                      context,
                      icon: Icons.receipt_long,
                      title: 'My Orders',
                      subtitle: 'Order history',
                      color: Colors.amber,
                      onTap: () => Navigator.pushNamed(context, '/my-orders'),
                    ),
                    _buildMenuCard(
                      context,
                      icon: Icons.confirmation_number,
                      title: 'My Tickets',
                      subtitle: 'View tickets',
                      color: Colors.pink,
                      onTap: () => Navigator.pushNamed(context, '/my-tickets'),
                    ),
                    _buildMenuCard(
                      context,
                      icon: Icons.person,
                      title: 'Profile',
                      subtitle: 'Edit Profile',
                      color: Colors.cyan,
                      onTap: () => Navigator.pushNamed(context, '/profile'),
                    ),
                    
                    // Scanner feature (for scanners and admins)
                    if (authService.user?.isScanner ?? false)
                      _buildMenuCard(
                        context,
                        icon: Icons.qr_code_scanner,
                        title: 'Scanner',
                        subtitle: 'Scan tickets',
                        color: Colors.blue,
                        onTap: () => Navigator.pushNamed(context, '/scanner'),
                      ),
                    
                    // Admin features (admin only)
                    if (isAdmin) ...[
                      _buildMenuCard(
                        context,
                        icon: Icons.dashboard,
                        title: 'Dashboard',
                        subtitle: 'View stats',
                        color: Colors.purple,
                        onTap: () => Navigator.pushNamed(context, '/dashboard'),
                      ),
                      _buildMenuCard(
                        context,
                        icon: Icons.event,
                        title: 'Events',
                        subtitle: 'Manage events',
                        color: Colors.green,
                        onTap: () => Navigator.pushNamed(context, '/events'),
                      ),
                      _buildMenuCard(
                        context,
                        icon: Icons.shopping_cart,
                        title: 'Orders',
                        subtitle: 'View orders',
                        color: Colors.orange,
                        onTap: () => Navigator.pushNamed(context, '/orders'),
                      ),
                      _buildMenuCard(
                        context,
                        icon: Icons.people,
                        title: 'Users',
                        subtitle: 'Manage users',
                        color: Colors.teal,
                        onTap: () => Navigator.pushNamed(context, '/users'),
                      ),
                      _buildMenuCard(
                        context,
                        icon: Icons.door_front_door,
                        title: 'Gates',
                        subtitle: 'Manage gates',
                        color: Colors.blueGrey,
                        onTap: () => Navigator.pushNamed(context, '/gates'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: color,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
