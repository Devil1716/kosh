import 'package:flutter/material.dart';

enum SpendCategory {
  food('Food', Icons.restaurant_outlined),
  travel('Travel', Icons.directions_bus_outlined),
  bills('Bills', Icons.receipt_long_outlined),
  shopping('Shopping', Icons.shopping_bag_outlined),
  health('Health', Icons.favorite_outline),
  fun('Fun', Icons.sports_esports_outlined),
  salary('Salary', Icons.payments_outlined),
  freelance('Freelance', Icons.laptop_mac_outlined),
  other('Other', Icons.more_horiz);

  const SpendCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  bool get isIncome => this == salary || this == freelance;
}
