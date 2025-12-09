import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/product_model.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final _uuid = const Uuid();

  CollectionReference get _products => _db.collection('products');

  Future<String> uploadImage(File file, String supplierId) async {
    final id = _uuid.v4();
    final ref = _storage.ref().child('product_images/$supplierId/$id.jpg');
    final upload = await ref.putFile(file);
    return await upload.ref.getDownloadURL();
  }

  Future<void> addProduct(Product p) async {
    await _products.add(p.toMap());
  }

  Future<void> updateProduct(String id, Map<String, dynamic> data) async {
    await _products.doc(id).update(data);
  }

  Future<void> deleteProduct(String id) async {
    await _products.doc(id).delete();
  }

  Stream<List<Product>> streamProducts({String? supplierId, String? category}) {
    Query q = _products.orderBy('updatedAt', descending: true);
    if (supplierId != null) q = q.where('supplierId', isEqualTo: supplierId);
    if (category != null) q = q.where('category', isEqualTo: category);
    return q
        .snapshots()
        .map((snap) => snap.docs.map((d) => Product.fromDoc(d)).toList());
  }

  Future<Product> getProductById(String id) async {
    final doc = await _products.doc(id).get();
    return Product.fromDoc(doc);
  }
}
