import 'package:cloud_firestore/cloud_firestore.dart';

class InquiryService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _inquiries => _db.collection('inquiries');

  Future<String> createInquiry(
      String productId, String buyerId, String supplierId) async {
    final doc = await _inquiries.add({
      'productId': productId,
      'buyerId': buyerId,
      'supplierId': supplierId,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'open',
    });
    return doc.id;
  }

  Stream<QuerySnapshot> streamMessages(String inquiryId) {
    return _inquiries
        .doc(inquiryId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots();
  }

  Future<void> sendMessage(String inquiryId, String senderId, String text) {
    return _inquiries.doc(inquiryId).collection('messages').add({
      'senderId': senderId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
