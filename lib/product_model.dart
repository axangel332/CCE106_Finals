import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String supplierId;
  final String name;
  final String description;
  final String category;
  final double unitPrice;
  final int stockQty;
  final String imageUrl;
  final double discount;
  final bool isAvailable;
  final DateTime? createdAt;

  Product({
    required this.id,
    required this.supplierId,
    required this.name,
    required this.description,
    required this.category,
    required this.unitPrice,
    required this.stockQty,
    required this.imageUrl,
    this.discount = 0,
    this.isAvailable = true,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final map = {
      'supplierId': supplierId,
      'name': name,
      'description': description,
      'category': category,
      'unitPrice': unitPrice,
      'stockQty': stockQty,
      'imageUrl': imageUrl,
      'discount': discount,
      'isAvailable': isAvailable,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (createdAt != null) {
      map['createdAt'] = Timestamp.fromDate(createdAt!);
    }

    return map;
  }

  factory Product.fromMap(Map<String, dynamic> map, {String id = ''}) {
    try {
      return Product(
        id: id.isNotEmpty ? id : map['id']?.toString() ?? '',
        supplierId: map['supplierId']?.toString() ?? 'Unknown',
        name: map['name']?.toString() ?? 'Unnamed Product',
        description:
            map['description']?.toString() ?? 'No description available',
        category: map['category']?.toString() ?? 'Uncategorized',
        unitPrice: (map['unitPrice'] is num)
            ? (map['unitPrice'] as num).toDouble()
            : (double.tryParse(map['unitPrice']?.toString() ?? '0') ?? 0.0),
        stockQty: (map['stockQty'] is num)
            ? (map['stockQty'] as num).toInt()
            : (int.tryParse(map['stockQty']?.toString() ?? '0') ?? 0),
        imageUrl: map['imageUrl']?.toString() ?? '',
        discount: (map['discount'] is num)
            ? (map['discount'] as num).toDouble()
            : (double.tryParse(map['discount']?.toString() ?? '0') ?? 0.0),
        isAvailable: map['isAvailable'] as bool? ?? true,
        createdAt: map['createdAt'] is Timestamp
            ? (map['createdAt'] as Timestamp).toDate()
            : null,
      );
    } catch (e) {
      // ignore: avoid_print
      print('❌ Error parsing product data: $e');
      // ignore: avoid_print
      print('Map data: $map');

      // Return a default product
      return Product(
        id: id.isNotEmpty
            ? id
            : 'error_${DateTime.now().millisecondsSinceEpoch}',
        supplierId: 'Unknown Supplier',
        name: 'Error Loading Product',
        description: 'Could not load product details',
        category: 'Uncategorized',
        unitPrice: 0.0,
        stockQty: 0,
        imageUrl: '',
        discount: 0,
        isAvailable: false,
      );
    }
  }

  factory Product.fromDoc(DocumentSnapshot doc) {
    return Product.fromMap(
      doc.data() as Map<String, dynamic>,
      id: doc.id,
    );
  }
}
