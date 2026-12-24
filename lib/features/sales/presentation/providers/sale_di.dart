import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_helper.dart';
import '../../data/repositories/sale_repository_impl.dart';
import '../../data/sources/sale_local_datasource.dart';
import '../../domain/repositories/i_sale_repository.dart';
import '../../domain/usecases/sale_usecases.dart';

final _saleLocalDataSourceProvider = Provider<SaleLocalDataSource>(
  (_) => SaleLocalDataSource(DatabaseHelper.instance),
);

final _saleRepositoryProvider = Provider<ISaleRepository>(
  (ref) => SaleRepositoryImpl(ref.watch(_saleLocalDataSourceProvider)),
);

final getEventsUseCaseProvider = Provider<GetEventsUseCase>(
  (ref) => GetEventsUseCase(ref.watch(_saleRepositoryProvider)),
);

final createEventUseCaseProvider = Provider<CreateEventUseCase>(
  (ref) => CreateEventUseCase(ref.watch(_saleRepositoryProvider)),
);

final updateEventUseCaseProvider = Provider<UpdateEventUseCase>(
  (ref) => UpdateEventUseCase(ref.watch(_saleRepositoryProvider)),
);

final deleteEventUseCaseProvider = Provider<DeleteEventUseCase>(
  (ref) => DeleteEventUseCase(ref.watch(_saleRepositoryProvider)),
);

final addExpenseUseCaseProvider = Provider<AddExpenseUseCase>(
  (ref) => AddExpenseUseCase(ref.watch(_saleRepositoryProvider)),
);

final updateExpenseUseCaseProvider = Provider<UpdateExpenseUseCase>(
  (ref) => UpdateExpenseUseCase(ref.watch(_saleRepositoryProvider)),
);

final deleteExpenseUseCaseProvider = Provider<DeleteExpenseUseCase>(
  (ref) => DeleteExpenseUseCase(ref.watch(_saleRepositoryProvider)),
);

final getSalesUseCaseProvider = Provider<GetSalesUseCase>(
  (ref) => GetSalesUseCase(ref.watch(_saleRepositoryProvider)),
);

final registerSaleUseCaseProvider = Provider<RegisterSaleUseCase>(
  (ref) => RegisterSaleUseCase(ref.watch(_saleRepositoryProvider)),
);

final addSalePaymentUseCaseProvider = Provider<AddSalePaymentUseCase>(
  (ref) => AddSalePaymentUseCase(ref.watch(_saleRepositoryProvider)),
);

final updateFullSaleUseCaseProvider = Provider<UpdateFullSaleUseCase>(
  (ref) => UpdateFullSaleUseCase(ref.watch(_saleRepositoryProvider)),
);

final updateSaleStatusUseCaseProvider = Provider<UpdateSaleStatusUseCase>(
  (ref) => UpdateSaleStatusUseCase(ref.watch(_saleRepositoryProvider)),
);

final updateSaleDetailsUseCaseProvider = Provider<UpdateSaleDetailsUseCase>(
  (ref) => UpdateSaleDetailsUseCase(ref.watch(_saleRepositoryProvider)),
);

final deleteSaleUseCaseProvider = Provider<DeleteSaleUseCase>(
  (ref) => DeleteSaleUseCase(ref.watch(_saleRepositoryProvider)),
);
