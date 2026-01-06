import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/user_service.dart';
import '../models/product.dart';
import '../widgets/paginated_list_view.dart';
import 'checkout_screen.dart';
import 'package:intl/intl.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  // Filters temporarily removed until server-side filtering is supported
  // String _searchQuery = '';
  // ProductType? _selectedCategory;

  String _formatCurrency(double amount) {
    return NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop Merch & Add-Ons'),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: PaginatedListView<Product>(
              isGrid: true,
              gridCrossAxisCount: 2,
              gridChildAspectRatio: 0.70,
              gridCrossAxisSpacing: 16,
              gridMainAxisSpacing: 16,
              fetchPage: (page) => context.read<UserService>().fetchPublicProductsPaginated(page: page, limit: 20),
              emptyState: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey[300]),
                    const SizedBox(height: 16),
                    Text('No products found', style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
              ),
              itemBuilder: (context, product, index) {
                return Card(
                  clipBehavior: Clip.antiAlias,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: product.imageUrl != null 
                          ? Image.network(
                              product.imageUrl!, 
                              fit: BoxFit.cover,
                              errorBuilder: (c,e,s) => Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, color: Colors.grey)),
                            )
                          : Container(color: Colors.grey[200], child: const Icon(Icons.shopping_bag, size: 40, color: Colors.grey)),
                      ),
                      Expanded(
                        flex: 4, // More space for content
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name, 
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), 
                                    maxLines: 2, 
                                    overflow: TextOverflow.ellipsis
                                  ),
                                  if (product.event != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Event: ${product.event!.title}', 
                                      style: TextStyle(fontSize: 10, color: Colors.grey[600]), 
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ]
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _formatCurrency(product.price), 
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor, 
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    )
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 32,
                                    child: FilledButton(
                                        style: FilledButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            visualDensity: VisualDensity.compact,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        onPressed: product.stock > 0 ? () {
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(builder: (_) => CheckoutScreen(
                                                    eventId: product.eventId,
                                                    initialProducts: {product.id: 1},
                                                ))
                                            );
                                        } : null,
                                        child: Text(product.stock > 0 ? 'Buy' : 'Out of Stock', style: const TextStyle(fontSize: 12)),
                                    ),
                                  )
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /*
  Widget _buildCategoryChip(ProductType? type, String label) {
    ...
  }
  */
}
