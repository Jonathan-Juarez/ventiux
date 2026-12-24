import '../../../../core/result/result.dart';
import '../entities/combo.dart';
import '../entities/product.dart';
import '../repositories/i_product_repository.dart';

class GetProductsUseCase {
  final IProductRepository _repository;
  const GetProductsUseCase(this._repository);

  Future<Result<List<Product>>> call({String? query, String? category}) =>
      _repository.getProducts(query: query, category: category);
}

class AddProductUseCase {
  final IProductRepository _repository;
  const AddProductUseCase(this._repository);

  Future<Result<int>> call(Product product) => _repository.addProduct(product);
}

class UpdateProductUseCase {
  final IProductRepository _repository;
  const UpdateProductUseCase(this._repository);

  Future<Result<void>> call(Product product) => _repository.updateProduct(product);
}

class AddStockUseCase {
  final IProductRepository _repository;
  const AddStockUseCase(this._repository);

  Future<Result<void>> call({
    required int productId,
    required int quantityAdded,
    required double investmentAmount,
    required String note,
  }) =>
      _repository.addStock(
        productId: productId,
        quantityAdded: quantityAdded,
        investmentAmount: investmentAmount,
        note: note,
      );
}

class DeleteProductUseCase {
  final IProductRepository _repository;
  const DeleteProductUseCase(this._repository);

  Future<Result<void>> call(int id) => _repository.deleteProduct(id);
}

class GetCombosUseCase {
  final IProductRepository _repository;
  const GetCombosUseCase(this._repository);

  Future<Result<List<Combo>>> call() => _repository.getCombos();
}

class AddComboUseCase {
  final IProductRepository _repository;
  const AddComboUseCase(this._repository);

  Future<Result<int>> call(Combo combo) => _repository.addCombo(combo);
}

class UpdateComboUseCase {
  final IProductRepository _repository;
  const UpdateComboUseCase(this._repository);

  Future<Result<void>> call(Combo combo) => _repository.updateCombo(combo);
}

class DeleteComboUseCase {
  final IProductRepository _repository;
  const DeleteComboUseCase(this._repository);

  Future<Result<void>> call(int id) => _repository.deleteCombo(id);
}
