import '../../../../core/result/result.dart';
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/i_product_repository.dart';
import '../models/combo_dto.dart';
import '../models/product_dto.dart';
import '../sources/product_local_datasource.dart';

class ProductRepositoryImpl implements IProductRepository {
  final ProductLocalDataSource _localDataSource;
  const ProductRepositoryImpl(this._localDataSource);

  @override
  Future<Result<List<Product>>> getProducts({String? query, String? category}) async {
    final result = await _localDataSource.getProducts(query: query, category: category);
    return switch (result) {
      Success(:final data) => Success(data.map((dto) => dto.toEntity()).toList()),
      Failure(:final message) => Failure(message),
    };
  }

  @override
  Future<Result<int>> addProduct(Product product) =>
      _localDataSource.insertProduct(ProductDto.fromEntity(product));

  @override
  Future<Result<void>> updateProduct(Product product) =>
      _localDataSource.updateProduct(ProductDto.fromEntity(product));

  @override
  Future<Result<void>> addStock({
    required int productId,
    required int quantityAdded,
    required double investmentAmount,
    required String note,
  }) =>
      _localDataSource.addStock(
        productId: productId,
        quantityAdded: quantityAdded,
        investmentAmount: investmentAmount,
        note: note,
      );

  @override
  Future<Result<void>> deleteProduct(int id) => _localDataSource.deleteProduct(id);

  @override
  Future<Result<List<Combo>>> getCombos() async {
    final result = await _localDataSource.getCombos();
    return switch (result) {
      Success(:final data) => Success(data.map((dto) => dto.toEntity()).toList()),
      Failure(:final message) => Failure(message),
    };
  }

  @override
  Future<Result<int>> addCombo(Combo combo) => _localDataSource.insertCombo(ComboDto.fromEntity(combo));

  @override
  Future<Result<void>> updateCombo(Combo combo) => _localDataSource.updateCombo(ComboDto.fromEntity(combo));

  @override
  Future<Result<void>> deleteCombo(int id) => _localDataSource.deleteCombo(id);
}
