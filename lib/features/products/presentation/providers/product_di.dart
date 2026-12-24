import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_helper.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../data/sources/product_local_datasource.dart';
import '../../domain/repositories/i_product_repository.dart';
import '../../domain/usecases/product_usecases.dart';

final _productLocalDataSourceProvider = Provider<ProductLocalDataSource>(
  (_) => ProductLocalDataSource(DatabaseHelper.instance),
);

final _productRepositoryProvider = Provider<IProductRepository>(
  (ref) => ProductRepositoryImpl(ref.watch(_productLocalDataSourceProvider)),
);

final getProductsUseCaseProvider = Provider<GetProductsUseCase>(
  (ref) => GetProductsUseCase(ref.watch(_productRepositoryProvider)),
);

final addProductUseCaseProvider = Provider<AddProductUseCase>(
  (ref) => AddProductUseCase(ref.watch(_productRepositoryProvider)),
);

final updateProductUseCaseProvider = Provider<UpdateProductUseCase>(
  (ref) => UpdateProductUseCase(ref.watch(_productRepositoryProvider)),
);

final addStockUseCaseProvider = Provider<AddStockUseCase>(
  (ref) => AddStockUseCase(ref.watch(_productRepositoryProvider)),
);

final deleteProductUseCaseProvider = Provider<DeleteProductUseCase>(
  (ref) => DeleteProductUseCase(ref.watch(_productRepositoryProvider)),
);

final getCombosUseCaseProvider = Provider<GetCombosUseCase>(
  (ref) => GetCombosUseCase(ref.watch(_productRepositoryProvider)),
);

final addComboUseCaseProvider = Provider<AddComboUseCase>(
  (ref) => AddComboUseCase(ref.watch(_productRepositoryProvider)),
);

final updateComboUseCaseProvider = Provider<UpdateComboUseCase>(
  (ref) => UpdateComboUseCase(ref.watch(_productRepositoryProvider)),
);

final deleteComboUseCaseProvider = Provider<DeleteComboUseCase>(
  (ref) => DeleteComboUseCase(ref.watch(_productRepositoryProvider)),
);
