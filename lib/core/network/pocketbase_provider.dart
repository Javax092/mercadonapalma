import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../constants/app_constants.dart';

final pocketBaseProvider = Provider<PocketBase>((ref) {
  return PocketBase(AppConstants.pocketBaseUrl);
});
