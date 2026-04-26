import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_dialogs.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _inputController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Configuration pour la RDC
  final String _countryCode = "+243";

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  // Détecte si la saisie est un numéro (commence par un chiffre)
  bool _isPhoneNumber(String input) => RegExp(r'^[0-9]').hasMatch(input.trim());

  // --- LOGIQUE DE QUOTA SMS (Firestore) ---
  Future<bool> _checkSmsQuota(String phoneNumber) async {
    final now = DateTime.now();
    final today = "${now.year}-${now.month}-${now.day}";
    final quotaDoc = FirebaseFirestore.instance.collection('sms_quotas').doc(phoneNumber);

    final doc = await quotaDoc.get();

    if (!doc.exists) {
      await quotaDoc.set({'date': today, 'count': 1});
      return true;
    }

    final data = doc.data()!;
    if (data['date'] != today) {
      await quotaDoc.set({'date': today, 'count': 1});
      return true;
    }

    if (data['count'] >= 2) {
      return false;
    }

    await quotaDoc.update({'count': FieldValue.increment(1)});
    return true;
  }

  // --- ENVOI EMAIL AVEC TA PAGE PERSONNALISÉE ---
  Future<void> _sendEmailReset(String email) async {
    var actionCodeSettings = ActionCodeSettings(
      url: 'https://dealgo.com/reset-password',
      handleCodeInApp: true,
      androidPackageName: 'com.dealgo.app',
      androidInstallApp: true,
      androidMinimumVersion: '1',
    );

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
        actionCodeSettings: actionCodeSettings,
      );

      if (mounted) {
        _showSuccess("Un lien de récupération a été envoyé à $email. Vérifiez vos spams.");
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Erreur lors de l'envoi de l'email.");
    }
  }

  // --- ENVOI SMS ---
  Future<void> _sendPhoneReset(String phone) async {
    String finalPhone = phone.trim();
    if (finalPhone.startsWith('0')) {
      finalPhone = _countryCode + finalPhone.substring(1);
    }

    bool canSend = await _checkSmsQuota(finalPhone);
    if (!canSend) {
      throw Exception("Limite de 2 tentatives par jour atteinte pour ce numéro.");
    }

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: finalPhone,
      verificationCompleted: (PhoneAuthCredential credential) {},
      verificationFailed: (FirebaseAuthException e) {
        _showError(e.message ?? "Échec de l'envoi du SMS.");
      },
      codeSent: (String verificationId, int? resendToken) {
        _showSuccess("Code de sécurité envoyé au $finalPhone.");
        // Navigation vers ta page OTP ici
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    String input = _inputController.text.trim();

    try {
      if (_isPhoneNumber(input)) {
        await _sendPhoneReset(input);
      } else {
        await _sendEmailReset(input);
      }
    } catch (e) {
      _showError(e.toString().replaceAll("Exception: ", ""));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              const Text(
                "Récupération",
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1),
              ),
              const SizedBox(height: 12),
              const Text(
                "Entrez votre email ou numéro. Pour les SMS, vous avez droit à 2 tentatives par jour.",
                style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 30),
              TextFormField(
                controller: _inputController,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                decoration: InputDecoration(
                  labelText: "Email ou Téléphone",
                  labelStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  prefixIcon: Icon(CupertinoIcons.mail, size: 18, color: scheme.primary.withValues(alpha: 0.6)),
                  filled: true,
                  fillColor: scheme.onSurface.withValues(alpha: 0.04),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: scheme.onSurface.withValues(alpha: 0.05)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: scheme.primary, width: 1.5),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return "Ce champ est requis";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CupertinoActivityIndicator())
                  : _buildGradientButton(scheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGradientButton(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      height: 54, // Hauteur réduite pour cohérence
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primary.withValues(alpha: 0.8)],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: ElevatedButton(
        onPressed: _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: const Text(
          "RÉINITIALISER",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5),
        ),
      ),
    );
  }

  void _showError(String m) => CustomDialogs.show(context,
      title: "Attention",
      message: m,
      icon: CupertinoIcons.exclamationmark_circle_fill,
      color: Colors.orange);

  void _showSuccess(String m) => CustomDialogs.show(
        context,
        title: "Succès",
        message: m,
        icon: CupertinoIcons.checkmark_circle_fill,
        color: Colors.green,
        buttonText: "Continuer",
        onPressed: () {
          Navigator.pop(context); // Ferme le dialogue
          Navigator.pop(context); // Retourne à la page de login
        },
      );
}