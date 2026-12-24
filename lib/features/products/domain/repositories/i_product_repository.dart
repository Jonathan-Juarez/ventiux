import '../../../../core/result/result.dart';
import '../entities/combo.dart';
import '../entities/product.dart';

abstract class IProductRepository {
  Future<Result<List<Product>>> getProducts({String? query, String? category});
  Future<Result<int>> addProduct(Product product);
  Future<Result<void>> updateProduct(Product product);
  Future<Result<void>> addStock({
    required int productId,
    required int quantityAdded,
    required double investmentAmount,
    required String note,
  });
  Future<Result<void>> deleteProduct(int id);
  Future<Result<List<Combo>>> getCombos();
  Future<Result<int>> addCombo(Combo combo);
  Future<Result<void>> updateCombo(Combo combo);
  Future<Result<void>> deleteCombo(int id);
}
