import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/product_matcher.dart';
import 'package:flutter_application_1/repository/products_repository.dart';
import 'package:flutter_application_1/screens/widgets/quantity_Controller.dart';
import 'package:flutter_application_1/utils/convert_to_pdf.dart';
import 'package:flutter_application_1/utils/core_utils.dart';
import 'package:flutter_application_1/utils/voice_billing_mixin.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeFetchProduct extends StatefulWidget {
  const BarcodeFetchProduct({super.key});

  @override
  State<BarcodeFetchProduct> createState() => _BarcodeFetchProductState();
}

class _BarcodeFetchProductState extends State<BarcodeFetchProduct>
    with VoiceBillingMixin {
  // ── Existing state ─────────────────────────
  Map<int, double> quantities = {};
  bool _showSearch = false;
  final _searchController = TextEditingController();
  final _customerNameCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  List<Products> allProducts = [];
  bool _isAvailable = false;
  Set<String> _typedCodes = {};
  bool _isProcessing = false;
  Set<String> _scannedBarcodes = {};
  bool _showScanner = false;

  @override
  void initState() {
    super.initState();
    initVoiceEngine();
  }

  @override
  void dispose() {
    disposeVoice();
    _searchController.dispose();
    _customerNameCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════
  // VOICE MATCH HANDLER
  // ══════════════════════════════════════════

  @override
  void handleVoiceMatchResponse(MatchResponse response, String whisperText) {
    switch (response.status) {
      case MatchStatus.highConfidence:
        _addVoiceProduct(
          product: response.bestMatch!.product,
          quantity: (response.extraction?.quantity ?? 1).toDouble(),
        );
        break;
      case MatchStatus.lowConfidence:
        showVoiceProductPicker(
          response: response,
          onProductSelected: (product, qty) {
            _addVoiceProduct(product: product, quantity: qty.toDouble());
          },
        );
        break;
      case MatchStatus.noMatch:
        showVoiceSnackBar(
          'Not found: "${response.extraction?.productKeyword ?? ""}"',
          Colors.orange,
        );
        break;
      case MatchStatus.noProducts:
        showVoiceSnackBar('No products in database!', Colors.red);
        break;
      case MatchStatus.empty:
        showVoiceSnackBar('No speech detected', Colors.orange);
        break;
    }
  }

  void _addVoiceProduct({required Products product, required double quantity}) {
    setState(() {
      final idx = allProducts.indexWhere((p) => p.id == product.id);
      if (idx >= 0) {
        final curQty = quantities[product.id!] ?? 1.0;
        quantities[product.id!] = curQty + quantity;
        showVoiceSnackBar(
          '${product.itemName} × ${(curQty + quantity).toStringAsFixed(0)}',
          Colors.blue,
        );
      } else {
        allProducts.insert(0, product);
        quantities[product.id!] = quantity;
        showVoiceSnackBar(
          '✅ ${product.itemName} × ${quantity.toStringAsFixed(0)}',
          Colors.green,
        );
      }
    });
  }

  // ══════════════════════════════════════════
  // BARCODE METHODS (unchanged logic)
  // ══════════════════════════════════════════

  Future<void> _fetchByBarcode(String code) async {
    final products = await ProductRepository.fetchProducts(code);
    setState(() {
      if (products != null && products.isNotEmpty) {
        allProducts.insertAll(0, products);
        CoreUtils.addProductSnackBar(context);
      } else {
        CoreUtils.checkBarcodeNotExists(context);
      }
    });
  }

  void _checkTypedBarcode() async {
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) {
      CoreUtils.checkBarcodeNotExists(context);
      return;
    }
    if (_typedCodes.contains(code)) {
      CoreUtils.checkBarcodeExists(context);
      _barcodeCtrl.clear();
      return;
    }
    _fetchByBarcode(code);
    _typedCodes.add(code);
    _barcodeCtrl.clear();
  }

  void _onBarcodeScanned(BarcodeCapture capture) async {
    if (_isProcessing) return;
    _isProcessing = true;
    final code = capture.barcodes.first.rawValue ?? '';
    if (_scannedBarcodes.contains(code)) {
      CoreUtils.checkBarcodeExists(context);
      await Future.delayed(const Duration(seconds: 1));
      _isProcessing = false;
      return;
    }
    _scannedBarcodes.add(code);
    _fetchByBarcode(code);
    await Future.delayed(const Duration(seconds: 1));
    _isProcessing = false;
  }

  void _removeProduct(Products product) {
    setState(() {
      allProducts.remove(product);
      _scannedBarcodes.remove(product.barcodeno.toString());
      _typedCodes.remove(product.barcodeno.toString());
      quantities.remove(product.id);
    });
  }

  // ══════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final filtered =
        allProducts.where((e) {
          return e.itemName.toLowerCase().contains(
            _searchController.text.toLowerCase(),
          );
        }).toList();

    final grandTotal = allProducts.fold(0.0, (sum, p) {
      return sum + ((quantities[p.id] ?? 1.0) * p.price);
    });

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: _buildAppBar(),
      floatingActionButton: _buildFloatingMic(),
      body: Column(
        children: [
          // ── Top section (total + barcode) ────
          _buildTopSection(grandTotal),

          // ── Scanner ─────────────────────────
          if (_showScanner)
            Container(
              height: 130,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: MobileScanner(onDetect: _onBarcodeScanned),
              ),
            ),

          // ── Voice status ────────────────────
          if (voiceStatus.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isRecording ? Colors.red.shade50 : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color:
                      isRecording ? Colors.red.shade200 : Colors.blue.shade200,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isProcessingVoice)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(
                      isRecording ? Icons.mic : Icons.check,
                      size: 14,
                      color:
                          isRecording
                              ? Colors.red.shade700
                              : Colors.blue.shade700,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    voiceStatus,
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          isRecording
                              ? Colors.red.shade700
                              : Colors.blue.shade700,
                    ),
                  ),
                  if (processingTime.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      '⚡$processingTime',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // ── Product list ────────────────────
          Expanded(
            child:
                filtered.isEmpty
                    ? _buildEmptyState()
                    : _buildProductList(filtered),
          ),

          // ── Bottom total bar ────────────────
          if (allProducts.isNotEmpty) _buildBottomBar(grandTotal),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // UI COMPONENTS
  // ══════════════════════════════════════════

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      title: const Text(
        'பில்',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
      actions: [
        // Search toggle
        IconButton(
          onPressed:
              () => setState(() {
                _showSearch = !_showSearch;
                if (_showSearch == false) _searchController.clear();
              }),
          icon: Icon(
            _showSearch ? Icons.search_off : Icons.search,
            color: _showSearch ? Colors.red : Colors.black87,
          ),
        ),

        // Scanner toggle
        IconButton(
          onPressed: () => setState(() => _showScanner = !_showScanner),
          icon: Icon(
            _showScanner ? Icons.qr_code_scanner : Icons.qr_code_2_outlined,
            color: _showScanner ? Colors.blue : Colors.black87,
          ),
        ),

        // PDF export
        if (allProducts.isNotEmpty)
          IconButton(
            onPressed: _showExportSheet,
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Colors.black87,
            ),
          ),

        // Voice settings
        IconButton(
          onPressed: () => showVoiceSettingsSheet(context),
          icon: Icon(
            Icons.settings_voice_outlined,
            color: isVoiceReady ? Colors.blue : Colors.grey,
            size: 22,
          ),
        ),
      ],
    );
  }

  Widget _buildTopSection(double grandTotal) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          // Search bar
          if (_showSearch) ...[
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'பொருளை தேடு...',
                hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade400),
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                        : null,
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Barcode input
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _barcodeCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    hintText: 'பார்கோடு எண்...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade400,
                    ),
                    prefixIcon: Icon(
                      Icons.qr_code_outlined,
                      size: 18,
                      color: Colors.grey.shade500,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onSubmitted: (_) => _checkTypedBarcode(),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _checkTypedBarcode,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'பொருட்கள் இல்லை',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'பார்கோடு / குரல் மூலம் சேர்க்கவும்',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildProductList(List<Products> products) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final qty = quantities[product.id] ?? 1.0;
        final itemTotal = qty * product.price;

        return Dismissible(
          key: ValueKey(product.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.red.shade400,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.delete_outline,
              color: Colors.white,
              size: 28,
            ),
          ),
          onDismissed: (_) => _removeProduct(product),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  // ── Image ───────────────────
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _buildProductImage(product.imagepath),
                  ),
                  const SizedBox(width: 10),

                  // ── Info ────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.itemName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              '₹${product.price.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (product.unit != null) ...[
                              Text(
                                ' / ${product.unit}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),

                        // ── Quantity control ──────
                        SizedBox(
                          height: 60,
                          child: QuantityCounter(
                            key: ValueKey('${product.id}_$qty'),
                            initialValue: qty,
                            onQuantityChanged: (val) {
                              setState(() {
                                quantities[product.id!] = val;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Total + delete ──────────
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Delete button
                      GestureDetector(
                        onTap: () => _removeProduct(product),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.red.shade400,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Item total
                      Text(
                        '₹${itemTotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar(double grandTotal) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Item count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${allProducts.length} items',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Spacer(),

            // Grand total
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'மொத்தம்',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                Text(
                  '₹${grandTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            // PDF button
            GestureDetector(
              onTap: _showExportSheet,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingMic() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (voiceStatus.isEmpty && !isRecording && !isProcessingVoice)
          Container(
            margin: const EdgeInsets.only(bottom: 80),
            child: buildMicButton(size: 56),
          )
        else
          Container(
            margin: const EdgeInsets.only(bottom: 80),
            child: buildMicButton(size: 56),
          ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // SHARED HELPERS
  // ══════════════════════════════════════════

  Widget _buildProductImage(String? imagePath) {
    if (imagePath == null || imagePath.trim().isEmpty) {
      return Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          color: Colors.grey.shade400,
          size: 28,
        ),
      );
    }
    final file = File(imagePath);
    if (!file.existsSync()) {
      return Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Colors.grey.shade400,
          size: 28,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        file,
        fit: BoxFit.cover,
        width: 60,
        height: 60,
        errorBuilder:
            (_, __, ___) => Icon(
              Icons.broken_image_outlined,
              color: Colors.grey.shade400,
              size: 28,
            ),
      ),
    );
  }

  void _showExportSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final grandTotal = allProducts.fold(0.0, (sum, p) {
          return sum + ((quantities[p.id] ?? 1.0) * p.price);
        });

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'பில் உருவாக்கு',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _customerNameCtrl,
                decoration: InputDecoration(
                  labelText: 'வாடிக்கையாளர் பெயர்',
                  hintText: 'பெயரை உள்ளிடுக',
                  prefixIcon: const Icon(Icons.person_outline),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Bill summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${allProducts.length} பொருட்கள்',
                      style: const TextStyle(fontSize: 14),
                    ),
                    Text(
                      '₹${grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_customerNameCtrl.text.isEmpty) {
                      Navigator.pop(ctx);
                      showVoiceSnackBar(
                        'வாடிக்கையாளர் பெயரை உள்ளிடவும்',
                        Colors.red,
                      );
                      return;
                    }
                    final billItems =
                        allProducts
                            .map((p) {
                              return BillItems(
                                itemName: p.itemName,
                                price: p.price,
                                quantity: quantities[p.id] ?? 1,
                              );
                            })
                            .toList()
                            .cast<BillItems>();

                    generatePdfFromProducts(
                      billItems,
                      grandTotal,
                      context,
                      _customerNameCtrl.text.trim(),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text(
                    'PDF உருவாக்கு',
                    style: TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}
