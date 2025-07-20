import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/provider/product_list_provider.dart';
import 'package:flutter_application_1/repository/products_repository.dart';
import 'package:flutter_application_1/screens/Add_products.dart';
import 'package:flutter_application_1/utils/core_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SearchProducts extends ConsumerStatefulWidget {
  const SearchProducts({super.key});

  @override
  ConsumerState<SearchProducts> createState() => _SearchProductsState();
}

class _SearchProductsState extends ConsumerState<SearchProducts> {
  String searchQuery = '';
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(productListProvider.notifier).getAllProducts();
    });
  }

  final _searchController = TextEditingController();
  @override
  @override
  Widget build(BuildContext context) {
    final listOfProducts = ref.watch(productListProvider);
    final searchProducts =
        listOfProducts.product?.where((e) {
          return e.itemName.toLowerCase().contains(searchQuery.toString());
        }).toList();
    final products = listOfProducts.product;

    if (listOfProducts.isLoading == true) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (listOfProducts.errorMessage != null) {
      return Scaffold(
        body: Center(child: Text("Error: ${listOfProducts.errorMessage}")),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SizedBox(
                height: 60,
                width: MediaQuery.of(context).size.width,
                child: TextFormField(
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    hintText: 'Search products',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (searchProducts == null || searchProducts.isEmpty)
                const Expanded(child: Center(child: Text("No products found.")))
              else
                Expanded(
                  child: GridView.builder(
                    itemCount: searchProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                        ),
                    itemBuilder: (context, index) {
                      final result = searchProducts[index];
                      return Container(
                        color: Colors.transparent,
                        child: Column(
                          children: [
                            Image.file(
                              File(result.imagepath),
                              height: 106,
                              width: 106,
                              fit: BoxFit.fill,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Flexible(
                                  child: Text(
                                    result.itemName,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (contxt) => AppProducts(
                                              updateProducts: result,
                                            ),
                                      ),
                                    );
                                  },
                                  icon: Icon(Icons.edit),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    final confirmed =
                                        await CoreUtils.deleteProductConfirm(
                                          context,
                                        );
                                    if (confirmed == true) {
                                      ProductRepository.deleteProducts(
                                        result.id!.toInt(),
                                      );
                                      setState(() {});
                                    } else {
                                      print('ommitted');
                                    }
                                  },
                                  icon: Icon(
                                    Icons.delete,
                                    color: Colors.redAccent,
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
      ),
    );
  }
}
