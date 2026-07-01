import 'package:pocketbase/pocketbase.dart';

import '../../../shared/models/app_user.dart';

class UsersRepository {
  UsersRepository(this._pb);

  final PocketBase _pb;

  Future<List<AppUser>> listByCompany(String companyId) async {
    final records = await _pb.collection('users').getFullList(
          sort: 'name',
          filter: 'company = "$companyId"',
        );
    return records.map(AppUser.fromRecord).toList();
  }
}
