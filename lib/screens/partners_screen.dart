import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';

class PartnersScreen extends StatelessWidget {
  const PartnersScreen({super.key});

  static final List<Map<String, String>> _partners = [
    {
      'name': 'Vital Digital Media',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Vital-Digital-Media-edited.png',
      'url': 'https://vitaldigitalmedia.net/',
      'buttonText': 'Visit Site',
      'description': 'Digital solutions provider',
    },
    {
      'name': 'Drip Emporium Store',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Drip-emporium-Logo.png',
      'url': 'https://dripemporium.store',
      'buttonText': 'Buy now',
      'description': 'Fashion & lifestyle store',
    },
    {
      'name': 'Muts Production',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Muts-Production-Logo.png',
      'url': 'https://muts.dripemporium.store',
      'buttonText': 'Shop now',
      'description': 'Creative production studio',
    },
    {
      'name': 'Sheng Mtaa',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Sheng-Mtaa.png',
      'url': 'https://shengmtaa.com',
      'buttonText': 'Chambua lugha',
      'description': 'Language & culture platform',
    },
    {
      'name': 'Blitz Secure Fast Delivery',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Blitz-Logo.png',
      'url': 'https://blitzparcel.com/',
      'buttonText': 'Visit site',
      'description': 'Fast & secure delivery',
    },
    {
      'name': 'Bainika Pods',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Bainika-Pods-Partner-Logo.png',
      'url': 'https://x.com/bainikah78168',
      'buttonText': 'Find us on X',
      'description': 'Audio content creators',
    },
    {
      'name': 'Aperture Studios Hub',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Aperture-Media-Partner-Logo.png',
      'url': 'https://www.linkedin.com/in/aperture-media-3a092425a',
      'buttonText': 'Find us on LinkedIn',
      'description': 'Media & photography',
    },
    {
      'name': 'Mwakale Tours & Safaris',
      'logo': 'https://triklecamp.com/wp-content/uploads/2025/07/Mwakale-Tours-Safaris-Partner-Logo.png',
      'url': 'https://www.facebook.com/share/193z5R5hBs/',
      'buttonText': 'Find us on Facebook',
      'description': 'Travel & safari experiences',
    },
  ];

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Hero Section
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Our Partners',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(blurRadius: 8, color: Colors.black54)],
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8B5CF6), Color(0xFFA855F7)],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -30,
                      top: 20,
                      child: Icon(Icons.handshake, size: 120, color: Colors.white.withOpacity(0.1)),
                    ),
                    Positioned(
                      left: 20,
                      bottom: 60,
                      child: Icon(Icons.business, size: 60, color: Colors.white.withOpacity(0.15)),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Intro Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.purple.shade50, Colors.blue.shade50],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.people, size: 32, color: Colors.purple.shade700),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Stronger Together',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'We\'re proud to work with amazing companies and organizations that share our vision of creating unforgettable experiences.',
                          style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.5),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Partner Count Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade600,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '${_partners.length} Trusted Partners',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Partners Grid
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildPartnerCard(context, _partners[index]),
                childCount: _partners.length,
              ),
            ),
          ),

          // Become a Partner CTA
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E293B), Color(0xFF334155)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_business, color: Colors.white, size: 32),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Become a Partner',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Interested in partnering with Pipita Tickets? We\'d love to explore collaboration opportunities.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade300,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pushNamed(context, '/contact'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      icon: const Icon(Icons.mail),
                      label: const Text(
                        'Contact Us',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildPartnerCard(BuildContext context, Map<String, String> partner) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo Container
          Expanded(
            flex: 3,
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: CachedNetworkImage(
                imageUrl: partner['logo']!,
                fit: BoxFit.contain,
                placeholder: (context, url) => Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.purple.shade300,
                  ),
                ),
                errorWidget: (context, url, error) => Icon(
                  Icons.business,
                  size: 40,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
          ),

          // Info Section
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    partner['name']!,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    partner['description']!,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),

          // Button
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ElevatedButton(
              onPressed: () => _launchUrl(partner['url']!),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Text(
                partner['buttonText']!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
