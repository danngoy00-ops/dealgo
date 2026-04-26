import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../widgets/headers/secondary_header.dart';
import '../../../widgets/empty_state.dart';
import '../../../features/sell/sell_product_page.dart';
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Aide & Contact",
        titleColor: textColor,
        backgroundColor: bgColor,
        actionIcon: CupertinoIcons.plus_circle,
        onActionPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const SellProductPage())),
      ),
      body: Column(
        children: [
          const Expanded(
            child: EmptyState(
              title: "Besoin d'aide ?",
              message: "Notre support est disponible 7j/7 pour vous accompagner dans vos démarches.",
              icon: CupertinoIcons.question_circle,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: Theme.of(context).primaryColor,
                onPressed: () {
                  // Action pour ouvrir l'email ou le chat
                },
                child: const Text("Contacter le support", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}