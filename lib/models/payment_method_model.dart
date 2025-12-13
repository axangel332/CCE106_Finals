// lib/models/payment_method_model.dart
import 'package:flutter/material.dart';

class PaymentMethod {
  final String id;
  final String name;
  final String type;
  final String icon;
  final String description;
  final bool isActive;

  PaymentMethod({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.description,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'icon': icon,
      'description': description,
      'isActive': isActive,
    };
  }

  factory PaymentMethod.fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      icon: map['icon'] ?? '',
      description: map['description'] ?? '',
      isActive: map['isActive'] ?? true,
    );
  }

  // Get icon data based on type
  IconData get iconData {
    switch (type.toLowerCase()) {
      case 'cash':
        return Icons.money;
      case 'card':
        return Icons.credit_card;
      case 'bank':
        return Icons.account_balance;
      case 'wallet':
        return Icons.wallet;
      default:
        return Icons.payment;
    }
  }

  // Get color based on type
  Color get color {
    switch (type.toLowerCase()) {
      case 'cash':
        return Colors.green;
      case 'card':
        return Colors.blue;
      case 'bank':
        return Colors.purple;
      case 'wallet':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  // Static list of available payment methods
  static List<PaymentMethod> get defaultMethods {
    return [
      PaymentMethod(
        id: 'cash_on_delivery',
        name: 'Cash on Delivery',
        type: 'cash',
        icon: 'money',
        description: 'Pay when you receive your order',
      ),
      PaymentMethod(
        id: 'credit_card',
        name: 'Credit/Debit Card',
        type: 'card',
        icon: 'credit_card',
        description: 'Pay securely with your card',
      ),
      PaymentMethod(
        id: 'gcash',
        name: 'GCash',
        type: 'wallet',
        icon: 'phone_android',
        description: 'Pay using GCash wallet',
      ),
      PaymentMethod(
        id: 'bank_transfer',
        name: 'Bank Transfer',
        type: 'bank',
        icon: 'account_balance',
        description: 'Transfer to our bank account',
      ),
    ];
  }
}
