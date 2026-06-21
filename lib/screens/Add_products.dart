import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/product_matcher.dart';
import 'package:flutter_application_1/repository/products_repository.dart';
import 'package:flutter_application_1/screens/homepage.dart';
import 'package:flutter_application_1/utils/core_utils.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class AppProducts extends StatefulWidget {
  final Products? updateProducts;
  const AppProducts({super.key, this.updateProducts});

  @override
  State<AppProducts> createState() => _AppProductsState();
}

class _AppProductsState extends State<AppProducts> {
  // ── Controllers ────────────────────────────
  final _itemNameCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // ── State ──────────────────────────────────
  final ImagePicker _picker = ImagePicker();
  XFile? _newImageFile;
  String? _existingImagePath;
  bool _showScanner = false;
  String? _selectedUnit;
  bool _isSaving = false;

  // ── Profit state (separate from text) ──────
  double _profitCost = 0;
  double _profitPrice = 0;

  static const List<String> _unitOptions = [
    'piece',
    'kg',
    'g',
    '100g',
    '200g',
    '250g',
    '500g',
    'litre',
    'ml',
    '100ml',
    '200ml',
    '500ml',
    'dozen',
    'pack',
    'box',
    'bottle',
    'bunch',
  ];

  bool get _isUpdateMode => widget.updateProducts != null;

  String? get _currentImagePath {
    if (_newImageFile != null) return _newImageFile!.path;
    if (_existingImagePath?.isNotEmpty == true) return _existingImagePath;
    return null;
  }

  @override
  void initState() {
    super.initState();

    // Add listeners for profit indicator ONLY
    _costCtrl.addListener(_updateProfit);
    _priceCtrl.addListener(_updateProfit);

    if (_isUpdateMode) {
      final p = widget.updateProducts!;
      _itemNameCtrl.text = p.itemName;
      _barcodeCtrl.text = p.barcodeno.toString();
      _quantityCtrl.text = p.quantity.toString();
      _costCtrl.text = p.cost.toString();
      _priceCtrl.text = p.price.toString();
      _existingImagePath = p.imagepath.isEmpty ? null : p.imagepath;
      _profitCost = p.cost;
      _profitPrice = p.price;

      if (p.unit != null && _unitOptions.contains(p.unit)) {
        _selectedUnit = p.unit;
      }
    }
  }

  // ── Only update profit state, not full rebuild ──
  void _updateProfit() {
    final cost = double.tryParse(_costCtrl.text) ?? 0;
    final price = double.tryParse(_priceCtrl.text) ?? 0;

    if (cost != _profitCost || price != _profitPrice) {
      // Use microtask to avoid calling setState during build
      Future.microtask(() {
        if (mounted) {
          setState(() {
            _profitCost = cost;
            _profitPrice = price;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _costCtrl.removeListener(_updateProfit);
    _priceCtrl.removeListener(_updateProfit);
    _itemNameCtrl.dispose();
    _barcodeCtrl.dispose();
    _quantityCtrl.dispose();
    _costCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // ← Prevents keyboard from resizing scaffold
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios, size: 20),
        ),
        title: Text(
          _isUpdateMode ? 'பொருளை மாற்று' : 'புதிய பொருள் சேர்',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          // ← This handles keyboard overlap properly
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image section ─────────────────
              // RepaintBoundary prevents image from
              // rebuilding when keyboard opens
              RepaintBoundary(child: _buildImageSection()),
              const SizedBox(height: 16),

              // ── Scanner ───────────────────────
              if (_showScanner)
                RepaintBoundary(
                  child: Container(
                    height: 200,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: MobileScanner(onDetect: _onBarcodeDetected),
                    ),
                  ),
                ),

              // ── Product info card ─────────────
              _buildProductInfoCard(),
              const SizedBox(height: 16),

              // ── Price card ────────────────────
              _buildPriceCard(),
              const SizedBox(height: 24),

              // ── Save button ───────────────────
              _buildSaveButton(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // CARDS - Extracted as separate methods
  // to minimize rebuild scope
  // ══════════════════════════════════════════

  Widget _buildProductInfoCard() {
    return _buildCard(
      title: 'பொருள் தகவல்',
      icon: Icons.inventory_2_outlined,
      children: [
        _buildTextField(
          controller: _itemNameCtrl,
          label: 'பொருளின் பெயர்',
          hint: 'எ.கா: Colgate Total, அரிசி',
          icon: Icons.label_outline,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _barcodeCtrl,
          label: 'பார்கோடு எண்',
          hint: 'எண்ணை உள்ளிடுக',
          icon: Icons.qr_code_outlined,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          suffixIcon: IconButton(
            onPressed: () => setState(() => _showScanner = !_showScanner),
            icon: Icon(
              _showScanner ? Icons.qr_code_scanner : Icons.qr_code_2_outlined,
              color: Colors.blue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceCard() {
    return _buildCard(
      title: 'விலை மற்றும் அளவு',
      icon: Icons.currency_rupee,
      children: [
        // Quantity + Unit row
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _buildTextField(
                controller: _quantityCtrl,
                label: 'அளவு',
                hint: '0.0',
                icon: Icons.scale_outlined,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(flex: 3, child: _buildUnitDropdown()),
          ],
        ),
        const SizedBox(height: 12),

        // Cost + Price row
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _costCtrl,
                label: 'கொள்முதல் ₹',
                hint: '0.00',
                icon: Icons.arrow_downward,
                iconColor: Colors.red.shade400,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _priceCtrl,
                label: 'விற்பனை ₹',
                hint: '0.00',
                icon: Icons.arrow_upward,
                iconColor: Colors.green.shade600,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Profit - uses isolated state variables
        _buildProfitIndicator(),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _onSavePressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          disabledBackgroundColor: Colors.blue.shade200,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 2,
        ),
        child:
            _isSaving
                ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text('சேமிக்கிறது...', style: TextStyle(fontSize: 18)),
                  ],
                )
                : Text(
                  _isUpdateMode ? '✅ மாற்றங்களை சேமி' : '➕ பொருளை சேர்',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // REUSABLE WIDGETS
  // ══════════════════════════════════════════

  Widget _buildCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    Color? iconColor,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    Widget? suffixIcon,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textCapitalization: textCapitalization,
      // ← Prevents unnecessary rebuilds on focus change
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
        labelStyle: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        prefixIcon: Icon(
          icon,
          size: 18,
          color: iconColor ?? Colors.grey.shade500,
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blue, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _buildUnitDropdown() {
    return DropdownButtonFormField<String>(
      value: _unitOptions.contains(_selectedUnit) ? _selectedUnit : null,
      decoration: InputDecoration(
        labelText: 'அலகு (Unit)',
        labelStyle: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        prefixIcon: Icon(
          Icons.straighten_outlined,
          size: 18,
          color: Colors.grey.shade500,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blue, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
      hint: const Text('தேர்வு', style: TextStyle(fontSize: 13)),
      isExpanded: true,
      items:
          _unitOptions.map((unit) {
            return DropdownMenuItem(
              value: unit,
              child: Text(unit, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
      onChanged: (val) => setState(() => _selectedUnit = val),
    );
  }

  // ── Uses isolated _profitCost/_profitPrice ──
  // NOT reading from controllers directly
  Widget _buildProfitIndicator() {
    if (_profitCost <= 0 || _profitPrice <= 0) {
      return const SizedBox.shrink();
    }

    final profit = _profitPrice - _profitCost;
    final margin = profit / _profitPrice * 100;
    final isProfit = profit >= 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isProfit ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isProfit ? Colors.green.shade200 : Colors.red.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isProfit ? Icons.trending_up : Icons.trending_down,
            size: 16,
            color: isProfit ? Colors.green.shade700 : Colors.red.shade700,
          ),
          const SizedBox(width: 8),
          Text(
            isProfit
                ? 'லாபம்: ₹${profit.toStringAsFixed(2)}'
                    ' (${margin.toStringAsFixed(1)}%)'
                : 'நஷ்டம்: ₹${profit.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isProfit ? Colors.green.shade700 : Colors.red.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _showImagePickerOptions,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      _currentImagePath != null
                          ? Colors.blue.shade200
                          : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: _buildImagePreview(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'பொருளின் படம்',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  _currentImagePath != null
                      ? 'படம் தேர்ந்தெடுக்கப்பட்டது ✅'
                      : 'படம் இல்லை (விரும்பினால் சேர்க்கலாம்)',
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        _currentImagePath != null
                            ? Colors.green.shade600
                            : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildImageButton(
                      icon: Icons.camera_alt_outlined,
                      label: 'Camera',
                      onTap: () => _pickImage(ImageSource.camera),
                    ),
                    const SizedBox(width: 8),
                    _buildImageButton(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: () => _pickImage(ImageSource.gallery),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    final path = _currentImagePath;
    if (path == null || path.isEmpty) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 36,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 4),
          Text(
            'படம் சேர்',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
        ],
      );
    }
    final file = File(path);
    if (!file.existsSync()) {
      return Icon(
        Icons.broken_image_outlined,
        size: 36,
        color: Colors.grey.shade400,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.file(
        file,
        fit: BoxFit.cover,
        width: 110,
        height: 110,
        errorBuilder:
            (_, __, ___) => Icon(
              Icons.broken_image_outlined,
              size: 36,
              color: Colors.grey.shade400,
            ),
      ),
    );
  }

  Widget _buildImageButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.blue.shade700),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ACTIONS
  // ══════════════════════════════════════════

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'படம் தேர்வு',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.camera_alt)),
                  title: const Text('Camera'),
                  subtitle: const Text('புகைப்படம் எடு'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.photo_library)),
                  title: const Text('Gallery'),
                  subtitle: const Text('தொகுப்பிலிருந்து தேர்வு'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (_currentImagePath != null)
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.red,
                      child: Icon(Icons.delete, color: Colors.white),
                    ),
                    title: const Text(
                      'படத்தை நீக்கு',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _newImageFile = null;
                        _existingImagePath = '';
                      });
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (image != null) setState(() => _newImageFile = image);
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    final code = capture.barcodes.first.rawValue ?? '';
    setState(() {
      _barcodeCtrl.text = code;
      _showScanner = false;
    });
  }

  void _onSavePressed() {
    if (_itemNameCtrl.text.trim().isEmpty) {
      _showError('பொருளின் பெயரை உள்ளிடுக');
      return;
    }
    if (_barcodeCtrl.text.trim().isEmpty) {
      _showError('பார்கோடு எண்ணை உள்ளிடுக');
      return;
    }
    if (_quantityCtrl.text.trim().isEmpty) {
      _showError('அளவை உள்ளிடுக');
      return;
    }
    if (_selectedUnit == null) {
      _showError('அலகை தேர்வு செய்க');
      return;
    }
    if (_costCtrl.text.trim().isEmpty) {
      _showError('கொள்முதல் விலையை உள்ளிடுக');
      return;
    }
    if (_priceCtrl.text.trim().isEmpty) {
      _showError('விற்பனை விலையை உள்ளிடுக');
      return;
    }
    _isUpdateMode ? _updateDetails() : _saveNewProduct();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveNewProduct() async {
    final barcode = int.tryParse(_barcodeCtrl.text);
    final quantity = double.tryParse(_quantityCtrl.text);
    final price = double.tryParse(_priceCtrl.text);
    final cost = double.tryParse(_costCtrl.text);

    if (barcode == null || quantity == null || price == null || cost == null) {
      _showError('எண்களை சரிபார்க்கவும்');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final exists = await ProductRepository.isBarcodeExists(
        barcode.toString(),
      );
      if (exists) {
        CoreUtils.checkBarcodeExists(context);
        setState(() => _isSaving = false);
        return;
      }
      await ProductRepository.insertproducts(
        Products(
          itemName: _itemNameCtrl.text.trim(),
          barcodeno: barcode,
          quantity: quantity,
          price: price,
          cost: cost,
          imagepath: _newImageFile?.path ?? '',
          unit: _selectedUnit,
        ),
      );
      ProductMatcher.instance.invalidateCache();
      if (mounted) {
        CoreUtils.addProductSuccess(context);
        _clearFields();
      }
    } catch (e) {
      _showError('சேமிக்க முடியவில்லை: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _updateDetails() async {
    final barcode = int.tryParse(_barcodeCtrl.text);
    final quantity = double.tryParse(_quantityCtrl.text);
    final price = double.tryParse(_priceCtrl.text);
    final cost = double.tryParse(_costCtrl.text);

    if (barcode == null || quantity == null || price == null || cost == null) {
      _showError('எண்களை சரிபார்க்கவும்');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ProductRepository.updateProduct(
        Products(
          id: widget.updateProducts!.id,
          itemName: _itemNameCtrl.text.trim(),
          barcodeno: barcode,
          quantity: quantity,
          price: price,
          cost: cost,
          imagepath: _newImageFile?.path ?? _existingImagePath ?? '',
          unit: _selectedUnit,
        ),
      );
      ProductMatcher.instance.invalidateCache();
      if (mounted) {
        CoreUtils.successfullyUpdated(context);
        await Future.delayed(const Duration(seconds: 1));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      _showError('மாற்ற முடியவில்லை: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _clearFields() {
    setState(() {
      _newImageFile = null;
      _selectedUnit = null;
      _profitCost = 0;
      _profitPrice = 0;
    });
    _itemNameCtrl.clear();
    _barcodeCtrl.clear();
    _quantityCtrl.clear();
    _costCtrl.clear();
    _priceCtrl.clear();
  }
}
