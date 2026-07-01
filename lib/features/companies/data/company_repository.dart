import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/api_error_mapper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/company.dart';

class CompanyRepository {
  CompanyRepository(this._pb);

  final PocketBase _pb;

  Future<Company?> getCurrentCompany(String? companyId) async {
    if (companyId == null || companyId.isEmpty) return null;
    final record = await _pb.collection('companies').getOne(companyId);
    return Company.fromRecord(record);
  }

  Future<Company> updateCompany(Company company) async {
    try {
      final record = await _pb.collection('companies').update(
        company.id,
        body: {
          'name': company.name,
          'document': company.document,
          'phone': company.phone,
          'city': company.city,
          'allow_negative_stock': company.allowNegativeStock,
          'default_min_stock': company.defaultMinStock,
          'demo_mode': company.demoMode,
        },
      );
      return Company.fromRecord(record);
    } on ClientException catch (error) {
      throw AppException(
        friendlyApiError(
          error,
          fallback: 'Não foi possível atualizar as configurações.',
        ),
      );
    }
  }
}
