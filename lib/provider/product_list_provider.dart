import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/products_repository.dart';
import 'package:riverpod/riverpod.dart';

class ProductState {
  final bool? isLoading;
  final List<Products>? product;
  final String? errorMessage;
  ProductState({this.isLoading = false, this.product, this.errorMessage});

  ProductState copyWith({
    final bool? isLoading,
    final List<Products>? product,
    final String? errorMessage,
  }) {
    return ProductState(
      isLoading: isLoading ?? this.isLoading,
      product: product ?? this.product,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class ProductNotifier extends StateNotifier<ProductState> {
  final ProductRepository _productRepository;
  ProductNotifier(this._productRepository) : super(ProductState());
  Future<void> getAllProducts() async {
    try {
      state = state.copyWith(isLoading: true);
      final result = await _productRepository.getproduct();
      state = state.copyWith(isLoading: false, product: result);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}

final productListProvider =
    StateNotifierProvider<ProductNotifier, ProductState>((ref) {
      final service = ProductRepository();
      return ProductNotifier(service);
    });
