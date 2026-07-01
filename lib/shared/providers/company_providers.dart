import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/pocketbase_provider.dart';
import '../../features/companies/data/company_repository.dart';
import '../models/company.dart';
import 'auth_providers.dart';

final companyRepositoryProvider = Provider<CompanyRepository>((ref) {
  return CompanyRepository(ref.watch(pocketBaseProvider));
});

final currentCompanyProvider = FutureProvider<Company?>((ref) async {
  final companyId = ref.watch(
    authControllerProvider.select((state) => state.user?.companyId),
  );
  return ref.watch(companyRepositoryProvider).getCurrentCompany(companyId);
});
