import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/database_provider.dart';
import '../../domain/domain.dart';
import '../repositories/category_repository.dart';

part 'category_providers.g.dart';

/// Access to categories.
@riverpod
CategoryRepository categoryRepository(Ref ref) =>
    CategoryRepository(ref.watch(appDatabaseProvider));

/// Every category, in display order.
@riverpod
Stream<List<Category>> categories(Ref ref) =>
    ref.watch(categoryRepositoryProvider).watchAll();
