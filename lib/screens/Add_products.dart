import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/models/productmodels.dart';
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
  @override
  void initState() {
    if (widget.updateProducts != null) {
      itemNamecontroller.text = widget.updateProducts!.itemName;
      barcodecontroller.text = widget.updateProducts!.barcodeno.toString();
      quantitycontroller.text = widget.updateProducts!.quantity.toString();
      costcontroller.text = widget.updateProducts!.cost.toString();
      pricecontroller.text = widget.updateProducts!.price.toString();
    }
    super.initState();
  }

  final updateProducts = true;
  final ImagePicker picker = ImagePicker();
  XFile? file;
  final itemNamecontroller = TextEditingController();
  final barcodecontroller = TextEditingController();
  final quantitycontroller = TextEditingController();
  final costcontroller = TextEditingController();
  final pricecontroller = TextEditingController();

  bool _showScanner = false;

  void _onBarcodeDetected(BarcodeCapture capture) {
    final barcode = capture.barcodes.first;
    final String code = barcode.rawValue ?? 'Unknown';

    setState(() {
      barcodecontroller.text = code;
      _showScanner = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    double size = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: Icon(Icons.arrow_back, size: 25),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 08),
                      child: Text(
                        'உருப்படியைச் சேர்க்கவும்',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 120,
                        width: size / 3,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child:
                            widget.updateProducts == null
                                ? file == null
                                    ? Column(
                                      children: [
                                        Expanded(
                                          child: Center(
                                            child: Text('வெற்று படம்'),
                                          ),
                                        ),
                                      ],
                                    )
                                    : Image.file(
                                      File(file!.path),
                                      fit: BoxFit.fill,
                                    )
                                : Image.file(
                                  File(widget.updateProducts!.imagepath),
                                ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 15),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            disabledBackgroundColor: Colors.grey[400],
                            disabledForegroundColor: Colors.grey[400],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          onPressed: () {
                            opencamera();
                          },
                          child: Text(
                            'படம்  எடுங்கள் 📷',
                            style: TextStyle(
                              fontFamily: 'Carlito',
                              fontSize: 13,
                              color: Colors.lightBlue[400],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'பொருளின் பெயர்',
                            style: TextStyle(
                              fontFamily: 'Carlito',
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          SizedBox(
                            height: 50,
                            width: size / 3,
                            child: TextField(
                              controller: itemNamecontroller,
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                hintText: 'Enter item name',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.withOpacity(0.6),
                                ),

                                disabledBorder: InputBorder.none,
                                border: InputBorder.none,
                                //contentPadding: EdgeInsets.only(left: 20),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'பார்கோடு எண்',
                            style: TextStyle(
                              fontFamily: 'Carlito',
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          SizedBox(
                            height: 50,
                            width: size / 3,
                            child: TextField(
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              controller: barcodecontroller,
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: false,
                              ),

                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _showScanner = !_showScanner;
                                    });
                                  },
                                  icon: Icon(Icons.qr_code_scanner_outlined),
                                ),
                                hintText: 'Enter BarCode',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.withOpacity(0.6),
                                ),

                                disabledBorder: InputBorder.none,
                                border: InputBorder.none,
                                //contentPadding: EdgeInsets.only(left: 20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10),
                if (_showScanner)
                  SizedBox(
                    height: 200,
                    child: MobileScanner(onDetect: _onBarcodeDetected),
                  ),
                Container(
                  width: size,
                  height: 1.5,
                  color: Colors.grey.withOpacity(0.1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                    horizontal: 5,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'விலை மற்றும் அளவு விவரங்கள் ⚖️',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 20,
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'அளவு',
                                  style: TextStyle(
                                    fontFamily: 'Carlito',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(
                                  height: 50,
                                  width: size / 2,
                                  child: TextField(
                                    controller: quantitycontroller,
                                    keyboardType:
                                        TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    textAlign: TextAlign.center,
                                    decoration: InputDecoration(
                                      hintText: 'Enter the quantity',
                                      hintStyle: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.withOpacity(0.6),
                                      ),

                                      disabledBorder: InputBorder.none,
                                      border: InputBorder.none,
                                      //contentPadding: EdgeInsets.only(left: 20),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 15),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'செலவு',
                                  style: TextStyle(
                                    fontFamily: 'Carlito',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(
                                  height: 50,
                                  width: size / 2,
                                  child: TextField(
                                    keyboardType:
                                        TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    controller: costcontroller,
                                    textAlign: TextAlign.center,
                                    decoration: InputDecoration(
                                      hintText: 'Enter the cost',
                                      hintStyle: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.withOpacity(0.6),
                                      ),

                                      disabledBorder: InputBorder.none,
                                      border: InputBorder.none,
                                      //contentPadding: EdgeInsets.only(left: 20),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 15),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'விலை',
                                  style: TextStyle(
                                    fontFamily: 'Carlito',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(
                                  height: 50,
                                  width: size / 2,
                                  child: TextField(
                                    controller: pricecontroller,
                                    keyboardType:
                                        TextInputType.numberWithOptions(),
                                    textAlign: TextAlign.center,
                                    decoration: InputDecoration(
                                      hintText: 'Enter the price',
                                      hintStyle: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.withOpacity(0.6),
                                      ),

                                      disabledBorder: InputBorder.none,
                                      border: InputBorder.none,
                                      //contentPadding: EdgeInsets.only(left: 20),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.lightBlue[300],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: EdgeInsets.all(10),
                  ),
                  onPressed: () {
                    setState(() {});
                    if (itemNamecontroller.text.isEmpty ||
                        barcodecontroller.text.isEmpty ||
                        quantitycontroller.text.isEmpty ||
                        costcontroller.text.isEmpty ||
                        pricecontroller.text.isEmpty) {
                      debugPrint('error occur in fields');
                      CoreUtils.addProductAlert(context);
                    } else {
                      if (widget.updateProducts == null) {
                        saveproduct(barcodecontroller.text);
                      } else {
                        _updateDetails();
                      }
                    }
                  },
                  child:
                      widget.updateProducts == null
                          ? Text(
                            'சேமிக்க',
                            style: TextStyle(
                              fontSize: 25,
                              color: Color.fromRGBO(255, 255, 255, 1),
                            ),
                          )
                          : Text(
                            'மாற்றம்',
                            style: TextStyle(
                              fontSize: 25,
                              color: Color.fromRGBO(255, 255, 255, 1),
                            ),
                          ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> opencamera() async {
    final XFile? image = await picker.pickImage(source: ImageSource.camera);

    setState(() {
      file = image;
    });
  }

  void saveproduct(String barcode) async {
    bool exists = await ProductRepository.isBarcodeExists(barcode);
    if (exists) {
      CoreUtils.checkBarcodeExists(context);
    } else {
      _insertproduct();
      CoreUtils.addProductSuccess(context);
      claerfields();
    }

    await Future.delayed(Duration(seconds: 1));

    // Navigator.push(
    //   context,
    //   MaterialPageRoute(builder: (context) => HomeScreen()),
    // );
  }

  _insertproduct() async {
    if (file == null) {
      print('select an image');
      return;
    }

    String quantityParse = quantitycontroller.text;
    String barcodeParse = barcodecontroller.text;
    String priceParse = pricecontroller.text;
    String costParse = costcontroller.text;
    int? barcode = int.tryParse(barcodeParse);
    double? quantity = double.tryParse(quantityParse);
    double? price = double.tryParse(priceParse);
    double? cost = double.tryParse(costParse);
    if (quantity == null || barcode == null || price == null || cost == null) {
      CoreUtils.invalidInputError(context);

      return;
    } else {
      final products = Products(
        itemName: itemNamecontroller.text,
        barcodeno: barcode,
        quantity: quantity,
        price: price,
        cost: cost,
        imagepath: file!.path,
      );
      await Future.delayed(Duration(seconds: 1));
      // CoreUtils.addProductSuccess(context);
      await ProductRepository.insertproducts(products);
    }
  }

  claerfields() {
    setState(() {
      file = null;
    });

    itemNamecontroller.clear();
    barcodecontroller.clear();
    quantitycontroller.clear();
    pricecontroller.clear();
    costcontroller.clear();
  }

  _updateDetails() async {
    String quantityParse = quantitycontroller.text;
    String barcodeParse = barcodecontroller.text;
    String priceParse = pricecontroller.text;
    String costParse = costcontroller.text;
    int? barcode = int.tryParse(barcodeParse);
    double? quantity = double.tryParse(quantityParse);
    double? price = double.tryParse(priceParse);
    double? cost = double.tryParse(costParse);
    if (quantity == null || barcode == null || price == null || cost == null) {
      CoreUtils.invalidInputError(context);

      return;
    } else {
      final products = Products(
        id: widget.updateProducts!.id,
        itemName: itemNamecontroller.text,
        barcodeno: barcode,
        quantity: quantity,
        price: price,
        cost: cost,
        imagepath:
            widget.updateProducts == null
                ? file!.path
                : widget.updateProducts!.imagepath,
      );
      CoreUtils.successfullyUpdated(context);
      await ProductRepository.updateProduct(products);
      claerfields();
    }
    await Future.delayed(Duration(seconds: 1));
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => HomeScreen()),
    );
  }
}
