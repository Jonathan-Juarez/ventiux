import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';
import 'product_di.dart';

part 'product_riverpod.freezed.dart';

@freezed
abstract class ProductState with _$ProductState {
  const ProductState._();

  const factory ProductState({
    @Default([]) List<Product> products,
    @Default([]) List<Product> allProducts,
    @Default([]) List<Combo> combos,
    @Default([]) List<String> availableCategories,
    @Default(false) bool isLoading,
    @Default('') String searchQuery,
    @Default('Todas') String selectedCategory,
    String? errorMessage,
  }) = _ProductState;

  Map<int, Product> get productsById => {
        for (final p in (allProducts.isNotEmpty ? allProducts : products))
          if (p.id != null) p.id!: p,
      };
  int get outOfStockCount => products.where((p) => p.stock <= 0).length;
  int get totalStockItems => products.fold(0, (sum, item) => sum + item.stock);
  double get inventoryValuation => products.fold(0.0, (sum, item) => sum + (item.stock * item.salePrice));
}

class ProductNotifier extends Notifier<ProductState> {
  Timer? _searchDebounce;

  @override
  ProductState build() {
    ref.onDispose(() => _searchDebounce?.cancel());
    return const ProductState();
  }

  Future<void> loadProducts({bool showLoading = true}) async {
    if (showLoading) state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(getProductsUseCaseProvider)(
      query: state.searchQuery,
      category: state.selectedCategory,
    );
    final isUnfiltered = state.selectedCategory == 'Todas' && state.searchQuery.trim().isEmpty;
    state = switch (result) {
      Success(:final data) => state.copyWith(
          products: data,
          allProducts: isUnfiltered ? data : state.allProducts,
          isLoading: false,
          availableCategories: isUnfiltered
              ? (data.map((p) => p.category).toSet().toList()..sort())
              : state.availableCategories,
        ),
      Failure(:final message) => state.copyWith(isLoading: false, errorMessage: message),
    };
  }

  Future<void> loadCombos() async {
    final result = await ref.read(getCombosUseCaseProvider)();
    state = switch (result) {
      Success(:final data) => state.copyWith(combos: data, errorMessage: null),
      Failure(:final message) => state.copyWith(errorMessage: message),
    };
  }

  Future<bool> addCombo(Combo combo) async {
    final result = await ref.read(addComboUseCaseProvider)(combo);
    return switch (result) {
      Success() => await _reloadCombosWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> updateCombo(Combo combo) async {
    final result = await ref.read(updateComboUseCaseProvider)(combo);
    return switch (result) {
      Success() => await _reloadCombosWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> deleteCombo(int id) async {
    final result = await ref.read(deleteComboUseCaseProvider)(id);
    return switch (result) {
      Success() => await _reloadCombosWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> _reloadCombosWithSuccess() async {
    await loadCombos();
    return true;
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    _searchDebounce?.cancel();
    if (query.trim().isEmpty) {
      loadProducts(showLoading: false);
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 250), () => loadProducts(showLoading: false));
  }

  void setSelectedCategory(String category) {
    state = state.copyWith(selectedCategory: category);
    loadProducts();
  }

  Future<bool> addProduct(Product product) async {
    final result = await ref.read(addProductUseCaseProvider)(product);
    return switch (result) {
      Success() => await _reloadWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> updateProduct(Product product) async {
    final result = await ref.read(updateProductUseCaseProvider)(product);
    return switch (result) {
      Success() => await _reloadWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> addStock({
    required int productId,
    required int quantityAdded,
    required double investmentAmount,
    required String note,
  }) async {
    final result = await ref.read(addStockUseCaseProvider)(
      productId: productId,
      quantityAdded: quantityAdded,
      investmentAmount: investmentAmount,
      note: note,
    );
    return switch (result) {
      Success() => await _reloadWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> deleteProduct(int id) async {
    final result = await ref.read(deleteProductUseCaseProvider)(id);
    return switch (result) {
      Success() => await _reloadWithSuccess(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> _reloadWithSuccess() async {
    await loadProducts();
    return true;
  }

  bool _setError(String message) {
    state = state.copyWith(errorMessage: message);
    return false;
  }
}

final productProvider = NotifierProvider<ProductNotifier, ProductState>(ProductNotifier.new);

const _savedCategoriesKey = 'product_saved_categories';
const _defaultCategories = [
  'Alimentos',
  'Bebidas',
  'Postres',
  'Libros',
  'Artesanías',
  'Ropa',
  'Tecnología',
];

// Gestiona las sugerencias de categorías guardadas localmente
class SavedCategoriesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    Future.microtask(_load);
    return List<String>.from(_defaultCategories);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_savedCategoriesKey);
    if (stored != null) {
      state = stored;
      return;
    }
    final merged = <String>[..._defaultCategories];
    for (final existing in ref.read(productProvider).availableCategories) {
      if (existing.trim().isNotEmpty && !merged.any((c) => c.toLowerCase() == existing.toLowerCase())) {
        merged.add(existing);
      }
    }
    state = merged;
  }

  Future<void> add(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    if (state.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    final updated = [...state, clean];
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedCategoriesKey, updated);
  }

  Future<void> remove(String name) async {
    final updated = state.where((c) => c.toLowerCase() != name.toLowerCase()).toList();
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedCategoriesKey, updated);
  }
}

final savedCategoriesProvider = NotifierProvider<SavedCategoriesNotifier, List<String>>(SavedCategoriesNotifier.new);
