import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../widgets/headers/secondary_header.dart';
import '../../../features/sell/sell_product_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);
    final Color cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Paramètres",
        titleColor: textColor,
        backgroundColor: bgColor,
        actionIcon: CupertinoIcons.plus_circle,
        onActionPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const SellProductPage())),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionTitle("Compte"),
          _buildSettingsCard(cardColor, [
            ListTile(
              leading: const Icon(CupertinoIcons.person, color: Colors.grey),
              title: Text("Informations personnelles", style: TextStyle(color: textColor, fontSize: 15)),
              trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
              onTap: () {},
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.lock, color: Colors.grey),
              title: Text("Sécurité & Mot de passe", style: TextStyle(color: textColor, fontSize: 15)),
              trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
              onTap: () {},
            ),
          ]),
          const SizedBox(height: 25),
          _buildSectionTitle("Préférences"),
          _buildSettingsCard(cardColor, [
            ListTile(
              leading: const Icon(CupertinoIcons.bell, color: Colors.grey),
              title: Text("Notifications Push", style: TextStyle(color: textColor, fontSize: 15)),
              trailing: CupertinoSwitch(
                value: _notificationsEnabled,
                onChanged: (val) => setState(() => _notificationsEnabled = val),
              ),
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.eye, color: Colors.grey),
              title: Text("Mode sombre", style: TextStyle(color: textColor, fontSize: 15)),
              trailing: Text(isDark ? "Activé" : "Désactivé", style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 5, bottom: 10),
      child: Text(title.toUpperCase(), 
        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
    );
  }

  Widget _buildSettingsCard(Color color, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(children: children),
    );
  }
}