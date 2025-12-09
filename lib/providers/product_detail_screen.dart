import 'package:flutter/material.dart';
import '../models/product_model.dart';
import 'package:fluttertoast/fluttertoast.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({required this.product, super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int qty = 1;
  double deliveryFee = 0.0; // can be dynamic using location
  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    double subtotal = p.unitPrice * qty;
    double discAmount = p.discount > 0 ? (p.discount / 100) * subtotal : 0;
    double total = subtotal - discAmount + deliveryFee;

    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (p.imageUrl.isNotEmpty)
            Image.network(p.imageUrl, height: 160, fit: BoxFit.cover),
          const SizedBox(height: 12),
          Text(p.description),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Price: ₱${p.unitPrice.toStringAsFixed(2)}'),
              const Spacer(),
              Text('In stock: ${p.stockQty}'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Quantity: '),
              IconButton(
                  onPressed: () => setState(() => qty = qty > 1 ? qty - 1 : 1),
                  icon: const Icon(Icons.remove)),
              Text('$qty'),
              IconButton(
                  onPressed: () => setState(() => qty++),
                  icon: const Icon(Icons.add)),
            ],
          ),
          const SizedBox(height: 12),
          Text('Discount: ${p.discount}%'),
          const SizedBox(height: 12),
          Text('Delivery: ₱${deliveryFee.toStringAsFixed(2)}'),
          const Divider(),
          Text('Subtotal: ₱${subtotal.toStringAsFixed(2)}'),
          Text('Discount amount: ₱${discAmount.toStringAsFixed(2)}'),
          Text('Total: ₱${total.toStringAsFixed(2)}',
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              // Example: open inquiry chat or send quote request
              Fluttertoast.showToast(
                  msg:
                      'Inquiry sent to supplier (mock). Total: ₱${total.toStringAsFixed(2)}');
            },
            child: const Text('Send Inquiry'),
          )
        ]),
      ),
    );
  }
}
