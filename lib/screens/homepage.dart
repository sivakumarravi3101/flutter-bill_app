import 'dart:io';

import 'package:flutter/material.dart';

import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/products_repository.dart';

import 'package:flutter_application_1/screens/Add_products.dart';
import 'package:flutter_application_1/screens/barcode_fetch_list.dart';
import 'package:flutter_application_1/screens/products_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final searchitems = ProductRepository.getproducts();
  @override
  Widget build(BuildContext context) {
    double size = MediaQuery.of(context).size.width;
    MaterialApp(debugShowCheckedModeBanner: false);
    return Scaffold(
      body: SafeArea(
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(),
                      SizedBox(width: 10),
                      Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 55),
                            child: Text(
                              'Hello',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            'RaviMeena',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SearchProducts(),
                        ),
                      );
                    },
                    icon: Icon(Icons.search, size: 50),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  height: 90,
                  width: size,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade300.withOpacity(0.4),
                        offset: Offset(0.7, 4),
                      ),
                    ],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 60,
                        width: size / 3,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              onPressed: () {},
                              icon: Icon(
                                Icons.file_download_outlined,
                                color: Colors.blueAccent,
                                fill: 0.5,
                                weight: 1,
                              ),
                            ),
                            Text('Stock IN'),
                          ],
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.only(left: 15),
                        height: 60,
                        width: size / 3,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Icon(
                              Icons.file_upload_outlined,
                              color: Color.fromRGBO(129, 37, 39, 1),
                              fill: 0.5,
                              weight: 1,
                            ),
                            Text('Stock OUT'),
                          ],
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.only(left: 12),
                        height: 60,
                        width: size / 7,
                        decoration: BoxDecoration(
                          color: Color.fromRGBO(255, 255, 255, 1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          onPressed: () {
                            // Navigator.push(
                            //   context,
                            //   MaterialPageRoute(
                            //     builder: (context) => BarcodeFetchProduct(),
                            //   ),
                            // );
                          },
                          icon: Icon(Icons.qr_code_scanner),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 10),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AppProducts(),
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.all(8),
                        height: 45,
                        decoration: BoxDecoration(
                          color: Colors.lightBlue[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            'உருப்படியைச் சேர்க்க',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color.fromRGBO(255, 255, 255, 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BarcodeFetchProduct(),
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.all(8),
                        height: 45,
                        decoration: BoxDecoration(
                          color: Colors.lightBlue[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            'பில்லிங் பிரிவுக்குச் செல்லவும்',

                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color.fromRGBO(255, 255, 255, 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),

              Expanded(
                child: FutureBuilder(
                  future: ProductRepository.getproducts(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      print(snapshot.data);
                      return Center(child: CircularProgressIndicator());
                    } else if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(child: Text('No products found'));
                    }
                    return SizedBox(
                      height: 200,
                      child: ListView.builder(
                        itemCount: snapshot.data!.length,
                        itemBuilder: (context, index) {
                          Products product = snapshot.data![index];
                          print(product.itemName);

                          return Container(
                            width: MediaQuery.of(context).size.width / 2,
                            margin: EdgeInsets.only(bottom: 10),
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      File(product.imagepath),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10),

                                // TEXT COLUMN (inside Expanded!)
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.itemName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 5),

                                      Row(
                                        children: [
                                          Text(
                                            'அளவு: ${product.quantity}',
                                            style: TextStyle(
                                              color: Colors.blueAccent,
                                              fontSize: 14,
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () async {
                                              final confirmed =
                                                  await deleteProductConfirm(
                                                    context,
                                                  );
                                              if (confirmed == true) {
                                                ProductRepository.deleteProducts(
                                                  product.id!.toInt(),
                                                );
                                                setState(() {});
                                              } else {
                                                print('ommitted');
                                              }
                                            },
                                            icon: Icon(Icons.delete),
                                          ),
                                          IconButton(
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder:
                                                      (context) => AppProducts(
                                                        updateProducts: product,
                                                      ),
                                                ),
                                              );
                                            },
                                            icon: Icon(
                                              Icons.edit_attributes_outlined,
                                            ),
                                          ),
                                        ],
                                      ),

                                      Text(
                                        product.barcodeno.toString(),
                                        style: TextStyle(fontSize: 10),
                                      ),
                                      SizedBox(height: 5),

                                      Row(
                                        children: [
                                          // Text(
                                          //   'செலவு: ₹${product.cost}',
                                          //   style: TextStyle(
                                          //     color: Colors.grey[700],
                                          //     fontSize: 13,
                                          //   ),
                                          // ),
                                          // SizedBox(width: 0),
                                          Text(
                                            'விலை: ₹${product.price}',
                                            style: TextStyle(
                                              color: Colors.grey[700],
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> deleteProductConfirm(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Color.fromRGBO(255, 255, 255, 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.warning_amber_outlined,
                  color: Colors.redAccent,
                  weight: 20,
                  size: 20,
                ),
                Expanded(
                  child: Text(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    ' பொருட்களை நீக்கவா?',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            content: Text('உருப்படிகளை நீக்குவதை உறுதி செய்கிறீர்களா '),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false), // No
                child: Text('இல்லை'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true), // Yes
                child: Text('ஆம் '),
              ),
            ],
          ),
    );
  }
}
