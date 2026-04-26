import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/custom_dialogs.dart';

class ResetPasswordFormPage extends StatefulWidget {
  final String oobCode; // Le code récupéré depuis l'URL du mail

  const ResetPasswordFormPage({super.key, required this.oobCode});

  @override
  State<ResetPasswordFormPage> createState() => _ResetPasswordFormPageState();
}

class _ResetPasswordFormPageState extends State<ResetPasswordFormPage> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isObscured = true;
  String? _userEmail; // Pour afficher l'email concerné (optionnel)

  @override
  void initState() {
    super.initState();
    _verifyCode();
  }

  // Vérifie si le code est valide dès l'ouverture de la page
  Future<void> _verifyCode() async {
    try {
      final email = await FirebaseAuth.instance.verifyPasswordResetCode(widget.oobCode);
      setState(() => _userEmail = email);
    } catch (e) {
      // Si le code est invalide ou expiré, on affiche une erreur immédiatement
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showError("Ce lien est invalide ou a déjà été utilisé.");
      });
    }
  }

  Future<void> _confirmReset() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // 1. Appliquer le nouveau mot de passe sur Firebase
      await FirebaseAuth.instance.confirmPasswordReset(
        code: widget.oobCode,
        newPassword: _passwordController.text.trim(),
      );

      if (!mounted) return;

      // 2. Succès : Dialogue Premium
      CustomDialogs.show(
        context,
        title: "Sécurité mise à jour",
        message: "Votre mot de passe a été modifié avec succès. Vous pouvez maintenant vous connecter à dealGO.",
        icon: CupertinoIcons.checkmark_seal_fill,
        color: Colors.green,
        onPressed: () {
          // Retour à la page de login (nettoie la pile de navigation)
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Une erreur est survenue.";
      if (e.code == 'expired-action-code') errorMessage = "Le lien a expiré.";
      if (e.code == 'invalid-action-code') errorMessage = "Le lien n'est plus valide.";
      if (e.code == 'weak-password') errorMessage = "Le mot de passe est trop faible.";
      
      _showError(errorMessage);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                const Text(
                  "Nouveau\nmot de passe", 
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.1, letterSpacing: -1),
                ),
                const SizedBox(height: 15),
                Text(
                  _userEmail != null 
                    ? "Réinitialisation pour : $_userEmail" 
                    : "Créez un mot de passe fort pour protéger votre compte dealGO.",
                  style: TextStyle(color: Colors.grey[600], fontSize: 15),
                ),
                const SizedBox(height: 40),
                
                // Champ Nouveau Mot de Passe
                _buildPasswordField(_passwordController, "Nouveau mot de passe", scheme),
                const SizedBox(height: 20),
                
                // Confirmation
                _buildPasswordField(_confirmController, "Confirmer le mot de passe", scheme, isConfirm: true),
                
                const SizedBox(height: 40),
                
                _isLoading 
                    ? const Center(child: CupertinoActivityIndicator())
                    : _buildSubmitButton(scheme),
                
                const SizedBox(height: 20),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text("Annuler", style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600)),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField(TextEditingController ctrl, String label, ColorScheme scheme, {bool isConfirm = false}) {
    return TextFormField(
      controller: ctrl,
      obscureText: _isObscured,
      style: const TextStyle(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(CupertinoIcons.lock_shield_fill, size: 20),
        suffixIcon: IconButton(
          icon: Icon(_isObscured ? CupertinoIcons.eye_slash : CupertinoIcons.eye, size: 18),
          onPressed: () => setState(() => _isObscured = !_isObscured),
        ),
        filled: true,
        fillColor: scheme.onSurface.withValues(alpha: 0.04),
        contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.onSurface.withValues(alpha: 0.05)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
      ),
      validator: (v) {
        if (v == null || v.length < 6) return "Minimum 6 caractères";
        if (isConfirm && v != _passwordController.text) return "Les mots de passe ne correspondent pas";
        return null;
      },
    );
  }

  Widget _buildSubmitButton(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primary.withValues(alpha: 0.8)],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: ElevatedButton(
        onPressed: _confirmReset,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: const Text(
          "ENREGISTRER LE MOT DE PASSE", 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
        ),
      ),
    );
  }

  void _showError(String m) => CustomDialogs.show(
    context, 
    title: "Attention", 
    message: m, 
    icon: CupertinoIcons.exclamationmark_triangle_fill,
    color: Colors.orange,
    onPressed: () => Navigator.pop(context),
  );

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }
}