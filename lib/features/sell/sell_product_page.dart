// ignore_for_file: use_build_context_synchronously
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';

import '../../widgets/headers/secondary_header.dart';
import 'package:dealgo/widgets/custom_dialogs.dart';
import '../../core/config/app_colors.dart';

class SellProductPage extends StatefulWidget {
  final Map<String, dynamic>? productToEdit;

  const SellProductPage({super.key, this.productToEdit});

  @override
  State<SellProductPage> createState() => _SellProductPageState();
}

class _SellProductPageState extends State<SellProductPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  String? _selectedCategory;
  String? _selectedSubCategory;
  String _selectedCurrency = "USD";
  bool _isNegotiable = false;
  bool _isLoading = false;
  bool _isLocating = false;
  bool _isAdmin = false;

  final List<dynamic> _images = []; 
  final ImagePicker _picker = ImagePicker();
  final List<Map<String, TextEditingController>> _specs = [];
  
  List<String> _categories = [];
  List<String> _subCategories = [];

  final String _imgBBKey = "5bfc1231561c5cdd90f46f9f2c329b0c";

  bool get _isEditing => widget.productToEdit != null;
  
  bool get _readOnlyMode {
    if (!_isEditing) return false;
    final currentUser = FirebaseAuth.instance.currentUser?.email;
    return _isAdmin && widget.productToEdit!['userId'] != currentUser;
  }

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _checkAdminStatus();
    
    if (_isEditing) {
      _fillDataForEdit();
    } else {
      _initAutoLocation();
    }
  }

  void _checkAdminStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.email).get();
      if (mounted && doc.exists) {
        setState(() => _isAdmin = doc.data()?['role'] == 'admin');
      }
    }
  }

  void _fillDataForEdit() {
    final data = widget.productToEdit!;
    _titleController.text = data['title'] ?? "";
    double displayPrice = (data['newPrice'] ?? data['price'] ?? 0.0).toDouble();
    _priceController.text = displayPrice == 0.0 ? "" : displayPrice.toString();
    _descController.text = data['description'] ?? "";
    _locationController.text = data['location'] ?? "";
    _selectedCategory = data['category'];
    _selectedSubCategory = data['subCategory'];
    _selectedCurrency = data['newCurrency'] ?? data['currency'] ?? "USD";
    _isNegotiable = data['isNegotiable'] ?? false;
    
    if (data['images'] != null) {
      _images.addAll(List<String>.from(data['images']));
    }

    if (data['specifications'] != null) {
      (data['specifications'] as Map<String, dynamic>).forEach((key, value) {
        _specs.add({
          "title": TextEditingController(text: key),
          "value": TextEditingController(text: value.toString()),
        });
      });
    }
    if (_selectedCategory != null) _fetchSubCategories(_selectedCategory!);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descController.dispose();
    _locationController.dispose();
    for (var spec in _specs) {
      spec["title"]?.dispose();
      spec["value"]?.dispose();
    }
    super.dispose();
  }

  // --- ACTIONS ---

  Future<void> _deleteProduct() async {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text("Supprimer l'article"),
        content: const Text("Voulez-vous vraiment supprimer cette annonce ?"),
        actions: [
          CupertinoDialogAction(child: const Text("Annuler"), onPressed: () => Navigator.pop(ctx)),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text("Supprimer"),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                final String productId = widget.productToEdit!['id'];
                final String sellerEmail = widget.productToEdit!['userId'];
                final batch = FirebaseFirestore.instance.batch();
                batch.delete(FirebaseFirestore.instance.collection('products').doc(productId));
                batch.update(FirebaseFirestore.instance.collection('users').doc(sellerEmail), {
                  'products_count': FieldValue.increment(-1)
                });
                await batch.commit();
                _showSuccess("Article supprimé.");
              } catch (e) {
                if (mounted) setState(() => _isLoading = false);
                _showError("Erreur lors de la suppression : $e");
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _submitProduct() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);
    try {
      List<String> finalImageUrls = [];
      for (var img in _images) {
        if (img is String) {
          finalImageUrls.add(img);
        } else if (img is File) {
          var request = http.MultipartRequest('POST', Uri.parse('https://api.imgbb.com/1/upload?key=$_imgBBKey'));
          request.files.add(await http.MultipartFile.fromPath('image', img.path));
          var response = await http.Response.fromStream(await request.send());
          if (response.statusCode == 200) {
            finalImageUrls.add(json.decode(response.body)['data']['url']);
          }
        }
      }

      Map<String, String> finalSpecs = {};
      for (var spec in _specs) {
        if (spec["title"]!.text.trim().isNotEmpty) {
          finalSpecs[spec["title"]!.text.trim()] = spec["value"]!.text.trim();
        }
      }

      double inputPrice = double.tryParse(_priceController.text) ?? 0.0;
      final String sellerEmail = widget.productToEdit?['userId'] ?? user.email!;
      
      final Map<String, dynamic> productMap = {
        'userId': sellerEmail,
        'title': _titleController.text.trim(),
        'category': _selectedCategory,
        'subCategory': _selectedSubCategory ?? "",
        'location': _locationController.text,
        'description': _descController.text.trim(),
        'images': finalImageUrls,
        'specifications': finalSpecs,
        'isNegotiable': _isNegotiable,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final WriteBatch batch = FirebaseFirestore.instance.batch();
      final DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(sellerEmail);

      if (_isEditing) {
        final DocumentReference prodRef = FirebaseFirestore.instance.collection('products').doc(widget.productToEdit!['id']);
        productMap['newPrice'] = inputPrice;
        productMap['newCurrency'] = _selectedCurrency;
        batch.update(prodRef, productMap);
      } else {
        final DocumentReference newDoc = FirebaseFirestore.instance.collection('products').doc();
        productMap['id'] = newDoc.id;
        productMap['status'] = 'active';
        productMap['createdAt'] = FieldValue.serverTimestamp();
        productMap['price'] = inputPrice;
        productMap['currency'] = _selectedCurrency;
        batch.set(newDoc, productMap);
        batch.update(userRef, {'products_count': FieldValue.increment(1)});
      }

      await batch.commit();
      if (mounted) {
        setState(() => _isLoading = false);
        _showSuccess("Annonce enregistrée avec succès.");
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }

  // --- LOGIQUE SECONDAIRE ---
  Future<void> _initAutoLocation() async {
    if (_readOnlyMode) return;
    if (mounted) setState(() => _isLocating = true);
    try {
      LocationPermission p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.whileInUse || p == LocationPermission.always) {
        Position pos = await Geolocator.getCurrentPosition();
        List<Placemark> marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty && mounted) {
          setState(() => _locationController.text = "${marks[0].locality}, ${marks[0].country}");
        }
      }
    } finally { if (mounted) setState(() => _isLocating = false); }
  }

  Future<void> _fetchCategories() async {
    final snap = await FirebaseFirestore.instance.collection('categories').orderBy('name').get();
    if (mounted) setState(() => _categories = snap.docs.map((d) => d['name'] as String).toList());
  }

  Future<void> _fetchSubCategories(String cat) async {
    final snap = await FirebaseFirestore.instance.collection('subcategories').where('parentCategory', isEqualTo: cat).get();
    if (mounted) setState(() => _subCategories = snap.docs.map((d) => d['name'] as String).toList());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: _readOnlyMode ? "Analyse de l'article" : (_isEditing ? "Modifier l'annonce" : "Vendre"),
        backgroundColor: bgColor,
        titleColor: isDark ? Colors.white : Colors.black,
        actionIcon: CupertinoIcons.question_circle,
        onActionPressed: () {}, 
      ),
      bottomNavigationBar: _buildBottomActions(isDark),
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 15),
                  _buildSectionLabel("Photos de l'article", isDark),
                  _buildImagePicker(isDark),
                  const SizedBox(height: 25),
                  _buildSectionLabel("Informations générales", isDark),
                  _buildPremiumField(_titleController, "Nom du produit", CupertinoIcons.tag_fill, isDark),
                  const SizedBox(height: 12),
                  _buildPriceSection(isDark),
                  const SizedBox(height: 12),
                  _buildCategorySection(isDark),
                  const SizedBox(height: 25),
                  _buildSectionLabel("Localisation", isDark),
                  _buildLocationField(isDark),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionLabel("Spécifications", isDark),
                      if (!_readOnlyMode)
                      IconButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setState(() => _specs.add({"title": TextEditingController(), "value": TextEditingController()}));
                        },
                        icon: const Icon(CupertinoIcons.add_circled_solid, color: AppColors.primary, size: 22),
                      )
                    ],
                  ),
                  ..._specs.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(child: _buildSimpleField(_specs[e.key]["title"]!, "Caractéristique", isDark)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildSimpleField(_specs[e.key]["value"]!, "Valeur", isDark)),
                        if (!_readOnlyMode)
                        IconButton(onPressed: () => setState(() => _specs.removeAt(e.key)), icon: const Icon(CupertinoIcons.minus_circle_fill, color: Colors.redAccent)),
                      ],
                    ),
                  )),
                  const SizedBox(height: 25),
                  _buildSectionLabel("Description", isDark),
                  _buildPremiumField(_descController, "Détails de l'article...", CupertinoIcons.text_quote, isDark, maxLines: 4),
                  const SizedBox(height: 15),
                  _buildNegotiableSwitch(isDark),
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildBottomActions(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 25),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121212) : Colors.white,
        border: Border(top: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black12, width: 0.5))
      ),
      child: _readOnlyMode
      ? Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _deleteProduct,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red.withValues(alpha: 0.1), foregroundColor: Colors.red, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Icon(CupertinoIcons.trash, size: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitProduct,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12))),
                  child: const Text("VALIDER L'EXAMEN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
            ),
          ],
        )
      : SizedBox(
          height: 50,
          child: CupertinoButton(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
            onPressed: _isLoading ? null : _submitProduct,
            child: Text(_isEditing ? "ENREGISTRER LES MODIFICATIONS" : "PUBLIER L'ANNONCE", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
          ),
        ),
    );
  }

  Widget _buildImagePicker(bool isDark) {
    return SizedBox(
      height: 95,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _readOnlyMode ? _images.length : _images.length + 1,
        itemBuilder: (ctx, i) {
          if (!_readOnlyMode && i == _images.length) {
            return GestureDetector(
              onTap: () async {
                final imgs = await _picker.pickMultiImage();
                if (imgs.isNotEmpty) setState(() => _images.addAll(imgs.map((e) => File(e.path))));
              },
              child: Container(
                width: 95,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(15)),
                child: const Icon(CupertinoIcons.camera, color: AppColors.primary),
              ),
            );
          }
          final image = _images[i];
          return Container(
            width: 95, margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15), 
              image: DecorationImage(image: image is File ? FileImage(image) : NetworkImage(image as String) as ImageProvider, fit: BoxFit.cover)
            ),
            child: _readOnlyMode ? null : Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => setState(() => _images.removeAt(i)),
                child: const Padding(padding: EdgeInsets.all(5), child: Icon(CupertinoIcons.xmark_circle_fill, color: Colors.white, size: 22)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPremiumField(TextEditingController ctrl, String label, IconData icon, bool isDark, {int maxLines = 1, TextInputType type = TextInputType.text}) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      enabled: !_readOnlyMode,
      keyboardType: type,
      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.w600, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
        filled: true,
        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildSimpleField(TextEditingController ctrl, String label, bool isDark) {
    return TextFormField(
      controller: ctrl,
      enabled: !_readOnlyMode,
      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.w600, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildPriceSection(bool isDark) {
    return Row(
      children: [
        Expanded(flex: 3, child: _buildPremiumField(_priceController, "Prix", CupertinoIcons.money_dollar_circle_fill, isDark, type: TextInputType.number)),
        const SizedBox(width: 10),
        Container(
          height: 55,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white, borderRadius: BorderRadius.circular(15)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCurrency,
              onChanged: _readOnlyMode ? null : (v) {
                HapticFeedback.selectionClick();
                setState(() => _selectedCurrency = v!);
              },
              items: ["USD", "CDF"].map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySection(bool isDark) {
    return Column(
      children: [
        _buildDropBox("Catégorie", _categories, _selectedCategory, CupertinoIcons.grid, _readOnlyMode ? null : (v) {
          setState(() { _selectedCategory = v; _selectedSubCategory = null; });
          if (v != null) _fetchSubCategories(v);
        }, isDark),
        if (_selectedCategory != null) ...[
          const SizedBox(height: 10),
          _buildDropBox("Sous-catégorie", _subCategories, _selectedSubCategory, CupertinoIcons.layers_fill, _readOnlyMode ? null : (v) => setState(() => _selectedSubCategory = v), isDark),
        ]
      ],
    );
  }

  Widget _buildDropBox(String hint, List<String> items, String? val, IconData icon, Function(String?)? fn, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: val, hint: Text(hint, style: const TextStyle(fontSize: 14)), isExpanded: true,
                items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
                onChanged: fn,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationField(bool isDark) {
    return Container(
      decoration: BoxDecoration(color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white, borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: const Icon(CupertinoIcons.location_solid, color: AppColors.primary, size: 20),
        title: Text(_locationController.text.isEmpty ? "Localisation" : _locationController.text, style: const TextStyle(fontSize: 14)),
        trailing: _readOnlyMode ? null : (_isLocating ? const CupertinoActivityIndicator(radius: 8) : const Icon(CupertinoIcons.refresh, size: 18)),
        onTap: _readOnlyMode ? null : _initAutoLocation,
      ),
    );
  }

  Widget _buildNegotiableSwitch(bool isDark) => Container(
    decoration: BoxDecoration(color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white, borderRadius: BorderRadius.circular(15)),
    child: SwitchListTile(
      title: const Text("Prix négociable", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      value: _isNegotiable,
      activeThumbColor: AppColors.primary,
      onChanged: _readOnlyMode ? null : (v) => setState(() => _isNegotiable = v),
    ),
  );

  Widget _buildSectionLabel(String text, bool isDark) => Padding(padding: const EdgeInsets.only(bottom: 10, left: 4), child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.black87)));
  Widget _buildLoadingOverlay() => Container(color: Colors.black54, child: const Center(child: CupertinoActivityIndicator(color: Colors.white)));
  void _showError(String m) => CustomDialogs.show(context, title: "Erreur", message: m, icon: CupertinoIcons.exclamationmark_triangle_fill, color: Colors.red);
  void _showSuccess(String m) => CustomDialogs.show(context, title: "Succès", message: m, icon: CupertinoIcons.check_mark, color: Colors.green, onPressed: () => Navigator.pop(context));
}