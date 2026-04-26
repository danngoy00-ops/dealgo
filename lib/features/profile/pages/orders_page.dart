import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../widgets/headers/secondary_header.dart';
import '../../../widgets/empty_state.dart';
import '../../../features/sell/sell_product_page.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Mes commandes",
        titleColor: textColor,
        backgroundColor: bgColor,
        actionIcon: CupertinoIcons.plus_circle,
        onActionPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const SellProductPage())),
      ),
      body: const EmptyState(
        title: "Aucune commande",
        message: "Vous n'avez pas encore effectué d'achats.",
        icon: CupertinoIcons.bag,
      ),
    );
  }
}