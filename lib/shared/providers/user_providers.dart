import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/pocketbase_provider.dart';
import '../../features/settings/data/users_repository.dart';
import '../models/app_user.dart';
import 'auth_providers.dart';

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  return UsersRepository(ref.watch(pocketBaseProvider));
});

final companyUsersProvider = FutureProvider<List<AppUser>>((ref) async {
  final companyId = ref.watch(
    authControllerProvider.select((state) => state.user?.companyId),
  );
  if (companyId == null) return [];
  return ref.watch(usersRepositoryProvider).listByCompany(companyId);
});
