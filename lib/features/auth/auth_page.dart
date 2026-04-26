// lib/features/auth/auth_page.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_dialogs.dart';
import 'forgot_password_page.dart';

class AuthPage extends StatefulWidget {
  final bool initialIsLogin;
  const AuthPage({super.key, this.initialIsLogin = true});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  late bool _isLogin;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final _nameController = TextEditingController(); 
  final _identifierController = TextEditingController(); 
  final _addressController = TextEditingController(); 
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isLogin = widget.initialIsLogin;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _identifierController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final String email = _identifierController.text.trim().toLowerCase();
    final String password = _passwordController.text.trim();

    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (!mounted) return;
        Navigator.pop(context);
      } else {
        UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(email) 
            .set({
          'uid': email, 
          'firebase_auth_id': userCredential.user!.uid,
          'email': email,
          'name': _nameController.text.trim(),
          'address': _addressController.text.trim(),
          'bio': "", 
          'profileImageUrl': "", 
          'role': 'user', 
          'isVerified': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        _showSuccess(
          "Bienvenue sur dealGO ! Votre compte a été créé avec succès.",
          onConfirm: () {
            if (mounted) setState(() => _isLogin = true);
          },
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message = "Une erreur est survenue.";
      if (e.code == 'user-not-found') message = "Identifiant inconnu.";
      if (e.code == 'wrong-password') message = "Mot de passe incorrect.";
      if (e.code == 'email-already-in-use') message = "Cet e-mail est déjà utilisé.";
      _showError(message);
    } catch (e) {
      if (!mounted) return;
      _showError("Erreur : ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.back, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isLogin ? "Heureux de vous revoir" : "Rejoindre dealGO",
                style: TextStyle(
                  fontSize: 30, 
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isLogin ? "Gérez vos ventes et achats facilement." : "Créez votre profil unique en quelques secondes.",
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54, 
                  fontSize: 15
                ),
              ),
              const SizedBox(height: 40),

              if (!_isLogin) ...[
                _buildField(_nameController, "Nom complet ou Boutique", CupertinoIcons.person),
                const SizedBox(height: 16),
              ],

              _buildField(_identifierController, "E-mail de connexion", CupertinoIcons.mail),
              const SizedBox(height: 16),

              if (!_isLogin) ...[
                _buildField(_addressController, "Ville et Quartier", CupertinoIcons.location),
                const SizedBox(height: 16),
              ],

              _buildField(_passwordController, "Mot de passe", CupertinoIcons.lock, isPassword: true),

              if (!_isLogin) ...[
                const SizedBox(height: 16),
                _buildField(
                  _confirmPasswordController, 
                  "Confirmez le mot de passe", 
                  CupertinoIcons.lock_shield, 
                  isPassword: true,
                  isConfirmField: true,
                ),
              ],

              if (_isLogin)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (context) => const ForgotPasswordPage())),
                    child: Text("Oublié ?", style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold)),
                  ),
                ),

              const SizedBox(height: 32),
              
              _isLoading 
                ? const Center(child: CupertinoActivityIndicator()) 
                : _primaryBtn(label: _isLogin ? "Se connecter" : "Créer mon compte", isDark: isDark),
              
              const SizedBox(height: 24),
              Center(
                child: _footerLink(
                  _isLogin ? "Pas de compte ? " : "Déjà membre ? ",
                  _isLogin ? "S'inscrire" : "Se connecter",
                  () => setState(() => _isLogin = !_isLogin)
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {bool isPassword = false, bool isConfirmField = false}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    bool obscured = isConfirmField ? _obscureConfirmPassword : _obscurePassword;

    return TextFormField(
      controller: ctrl,
      obscureText: isPassword ? obscured : false,
      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 15),
      validator: (v) {
        if (v == null || v.isEmpty) return "Ce champ est obligatoire";
        if (isConfirmField && v != _passwordController.text) return "Mots de passe différents";
        if (isPassword && v.length < 6) return "6 caractères minimum";
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 14),
        prefixIcon: Icon(icon, size: 20, color: isDark ? Colors.white70 : Colors.black45),
        suffixIcon: isPassword ? IconButton(
          icon: Icon(obscured ? CupertinoIcons.eye : CupertinoIcons.eye_slash, size: 20),
          onPressed: () => setState(() {
            if (isConfirmField) {
              _obscureConfirmPassword = !_obscureConfirmPassword;
            } else {
              _obscurePassword = !_obscurePassword;
            }
          }),
        ) : null,
        filled: true,
        // Utilisation de .withValues au lieu de .withOpacity
        fillColor: isDark 
            ? Colors.white.withValues(alpha: 0.05) 
            : Colors.black.withValues(alpha: 0.03),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: theme.primaryColor.withValues(alpha: 0.5), 
            width: 1.5
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      ),
    );
  }

  Widget _primaryBtn({required String label, required bool isDark}) => SizedBox(
    width: double.infinity,
    height: 56,
    child: ElevatedButton(
      onPressed: _submit,
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark ? Colors.white : Colors.black,
        foregroundColor: isDark ? Colors.black : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
      child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
    ),
  );

  Widget _footerLink(String text, String action, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.grey, fontSize: 14),
        children: [
          TextSpan(text: text),
          TextSpan(
            text: action, 
            style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)
          ),
        ],
      ),
    ),
  );

  void _showError(String m) => CustomDialogs.show(
    context, title: "Oups !", message: m, 
    icon: CupertinoIcons.exclamationmark_triangle_fill, color: Colors.orange
  );

  void _showSuccess(String m, {VoidCallback? onConfirm}) => CustomDialogs.show(
    context, title: "Succès", message: m, 
    icon: CupertinoIcons.checkmark_seal_fill, color: Colors.green, 
    buttonText: "Continuer", onPressed: onConfirm
  );
}