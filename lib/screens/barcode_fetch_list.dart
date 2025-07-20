import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/products_repository.dart';
import 'package:flutter_application_1/screens/widgets/quantity_Controller.dart';
import 'package:flutter_application_1/utils/convert_to_pdf.dart';
import 'package:flutter_application_1/utils/core_utils.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeFetchProduct extends StatefulWidget {
  const BarcodeFetchProduct({super.key});

  @override
  State<BarcodeFetchProduct> createState() => _BarcodeFetchProductState();
}

class _BarcodeFetchProductState extends State<BarcodeFetchProduct> {
  Map<int, double> quantities = {};
  final String query = '';
  bool search = true;
  final _searchController = TextEditingController();
  final String errorMsg = 'please enter customer name';
  final customerName = TextEditingController();
  final barcodecontroller = TextEditingController();
  List<Products> allProducts = [];

  Future<void> allProductsFetch(String fetchFromBarcode) async {
    final barcodeProduct = await ProductRepository.fetchProducts(
      fetchFromBarcode,
    );
    setState(() {
      if (barcodeProduct!.isNotEmpty) {
        allProducts.insertAll(0, barcodeProduct);
        CoreUtils.addProductSnackBar(context);
        if (allProducts.contains(fetchFromBarcode)) {
          print('already have');
          return;
        }
      } else {
        print('no product found on this $fetchFromBarcode');
        return CoreUtils.checkBarcodeNotExists(context);
      }
    });
  }

  bool isAvailabel = false;
  Set<String> typedCodes = {};
  void checkTypedCodes() async {
    if (typedCodes.contains(barcodecontroller.text)) {
      CoreUtils.checkBarcodeExists(context);
      await Future.delayed(Duration(seconds: 1));
      barcodecontroller.clear();
      isAvailabel = false;
      return;
    }

    setState(() {
      allProductsFetch(barcodecontroller.text.trim());
      typedCodes.add(barcodecontroller.text);
      barcodecontroller.clear();
    });
    await Future.delayed(Duration(seconds: 1));
    isAvailabel = false;
  }

  bool isProcessing = false;
  Set<String> scannedBarcodes = {};
  void foundBarcode(BarcodeCapture capture) async {
    if (isProcessing) return;
    isProcessing = true;
    final barcode = capture.barcodes.first;
    String? code = barcode.rawValue ?? '';

    if (scannedBarcodes.contains(code)) {
      CoreUtils.checkBarcodeExists(context);
      await Future.delayed(Duration(seconds: 1));
      isProcessing = false;
      return;
    }
    scannedBarcodes.add(code);
    setState(() {
      allProductsFetch(code);
    });

    await Future.delayed(Duration(seconds: 1));
    isProcessing = false;
  }

  bool visibleScanner = false;

  void _toggleScanner() {
    setState(() {
      visibleScanner = !visibleScanner;
    });
  }

  @override
  Widget build(BuildContext context) {
    final products =
        allProducts.where((e) {
          return e.itemName.toLowerCase().contains(
            _searchController.text.toLowerCase(),
          );
        }).toList();
    double grandTotal = allProducts.fold(0.0, (sum, product) {
      double qty = quantities[product.id] ?? 1.0;
      return sum + (qty * product.price);
    });
    return Scaffold(
      appBar: AppBar(
        actions: [
          Row(
            children: [
              search
                  ? IconButton(
                    onPressed: () {
                      setState(() {
                        search = false;
                      });
                    },
                    icon: Icon(Icons.search),
                  )
                  : IconButton(
                    onPressed: () {
                      setState(() {
                        search = true;
                      });
                    },
                    icon: Icon(Icons.search_off_outlined, color: Colors.red),
                  ),

              IconButton(
                onPressed: _toggleScanner,
                icon: Icon(Icons.qr_code_2_outlined),
              ),
              allProducts.isEmpty
                  ? SizedBox()
                  : IconButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (context) {
                          return SizedBox(
                            height: MediaQuery.of(context).size.height / 2,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: customerName,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      if (customerName.text.isEmpty) {
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'உங்கள் வாடிக்கையாளர் பெயரை உள்ளிடவும்',
                                            ),
                                            backgroundColor: Colors.redAccent,
                                            duration: Duration(seconds: 5),
                                          ),
                                        );
                                      } else {
                                        List<BillItems> billItems =
                                            products
                                                .map((product) {
                                                  double qty =
                                                      quantities[product.id] ??
                                                      1;
                                                  return BillItems(
                                                    itemName: product.itemName,
                                                    price: product.price,
                                                    quantity: qty,
                                                  );
                                                })
                                                .toList()
                                                .cast<BillItems>();

                                        generatePdfFromProducts(
                                          billItems,
                                          grandTotal,
                                          context,
                                          customerName.text.trim(),
                                        );
                                      }
                                    },
                                    child:
                                        customerName.text.isEmpty
                                            ? Text('வாடிக்கையாளர் பெயர்')
                                            : Text('நன்றி '),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                    icon: Icon(Icons.picture_as_pdf_rounded),
                  ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SizedBox(
                child:
                    search
                        ? SizedBox.shrink()
                        : TextFormField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  minimumSize: Size(60, 60),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {},
                child: Text(
                  grandTotal.toStringAsFixed(2),
                  style: TextStyle(color: Colors.white, fontSize: 22),
                ),
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: barcodecontroller,
                keyboardType: TextInputType.numberWithOptions(decimal: false),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  suffixIcon: IconButton(
                    onPressed: () {
                      if (barcodecontroller.text.isEmpty) {
                        CoreUtils.checkBarcodeNotExists(context);
                        return;
                      } else {
                        checkTypedCodes();
                        return;
                      }
                    },
                    icon: Icon(Icons.done),
                  ),
                ),
              ),

              Center(
                child: Column(
                  children: [
                    if (visibleScanner)
                      SizedBox(
                        height: 130,
                        child: MobileScanner(onDetect: foundBarcode),
                      ),

                    SizedBox(
                      height: MediaQuery.of(context).size.height / 1.6,
                      child: ListView.builder(
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final allproduct = products[index];
                          return Container(
                            margin: EdgeInsets.only(bottom: 10),
                            height: 140,
                            width: MediaQuery.of(context).size.width,
                            decoration: BoxDecoration(
                              color: Colors.white60,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.shade500.withOpacity(0.05),
                                  offset: Offset(0.01, 2),
                                ),
                              ],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Text(
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  '${allproduct.itemName} ',
                                  style: TextStyle(fontSize: 20),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      height: 100,
                                      width: 100,
                                      padding: EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Image.file(
                                        File(allproduct.imagepath),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Flexible(
                                      flex: 4,
                                      child: Column(
                                        children: [
                                          SizedBox(height: 4),

                                          QuantityCounter(
                                            key: ValueKey(
                                              '${allproduct.id}_${quantities[allproduct.id] ?? 1.0}',
                                            ),
                                            initialValue:
                                                quantities[allproduct.id!
                                                    .toInt()] ??
                                                1.0,
                                            onQuantityChanged: (val) {
                                              setState(() {
                                                quantities[allproduct.id!
                                                        .toInt()] =
                                                    val;
                                              });
                                            },
                                          ),

                                          Text(
                                            '₹ ${allproduct.price.toString()}',
                                            style: TextStyle(fontSize: 14),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Flexible(
                                      flex: 0,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          IconButton(
                                            onPressed: () {
                                              setState(() {
                                                allProducts.remove(allproduct);
                                                scannedBarcodes.remove(
                                                  allproduct.barcodeno
                                                      .toString(),
                                                );
                                                typedCodes.remove(
                                                  allproduct.barcodeno
                                                      .toString(),
                                                );
                                                quantities.remove(
                                                  allproduct.id,
                                                );
                                              });
                                            },
                                            icon: Icon(
                                              Icons.delete,
                                              color: Colors.redAccent,
                                              size: 36,
                                            ),
                                          ),
                                          Text(
                                            ' ${(quantities[allproduct.id] ?? 1.0) * allproduct.price}',
                                            style: TextStyle(fontSize: 24),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      // floatingActionButton: Align(
      //   alignment: Alignment.bottomCenter,
      //   child: ElevatedButton(
      //     style: ElevatedButton.styleFrom(
      //       minimumSize: Size(MediaQuery.of(context).size.width / 2, 60),
      //     ),
      //     onPressed: () {},
      //     child: Text(grandTotal.toStringAsFixed(2)),
      //   ),
      // ),
    );
  }
}
