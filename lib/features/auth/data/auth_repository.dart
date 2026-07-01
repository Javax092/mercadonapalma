import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_exception.dart';
import '../../../shared/models/app_user.dart';

class AuthRepository {
  AuthRepository(this._pb);

  final PocketBase _pb;

  AppUser? get currentUser {
    final model = _pb.authStore.model;
    if (!_pb.authStore.isValid || model is! RecordModel) return null;
    return AppUser.fromRecord(model);
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final auth =
          await _pb.collection('users').authWithPassword(email, password);
      final record = auth.record;

      if (record == null) {
        throw AppException('Falha ao autenticar: usuário não retornado.');
      }

      return AppUser.fromRecord(record);
    } on AppException {
      rethrow;
    } on ClientException catch (error) {
      throw AppException(_friendlyMessage(error, 'Não foi possível entrar.'));
    }
  }

  Future<AppUser> registerCompanyOwner({
    required String companyName,
    required String ownerName,
    required String email,
    required String password,
    String? document,
    String? phone,
  }) async {
    try {
      final user = await _pb.collection('users').create(
        body: {
          'email': email,
          'password': password,
          'passwordConfirm': password,
          'name': ownerName,
          'role': 'owner',
          'active': true,
        },
      );

      await _pb.collection('users').authWithPassword(email, password);

      final company = await _pb.collection('companies').create(
        body: {
          'name': companyName,
          'document': document,
          'phone': phone,
          'owner': user.id,
          'active': true,
          'plan': 'free',
        },
      );

      final updatedUser = await _pb.collection('users').update(
        user.id,
        body: {'company': company.id, 'role': 'owner', 'active': true},
      );

      _pb.authStore.save(_pb.authStore.token, updatedUser);
      return AppUser.fromRecord(updatedUser);
    } on ClientException catch (error) {
      throw AppException(
        _friendlyMessage(error, 'Não foi possível cadastrar.'),
      );
    }
  }

  Future<AppUser> createCompanyForCurrentUser({
    required String companyName,
    required String phone,
    required String city,
  }) async {
    final current = currentUser;
    if (current == null) {
      throw AppException('Faça login para criar seu mercadinho.');
    }
    if (companyName.trim().isEmpty) {
      throw AppException('Informe o nome do mercadinho.');
    }

    try {
      final body = {
        'name': companyName.trim(),
        'phone': phone.trim(),
        'owner': current.id,
        'active': true,
        'plan': 'free',
      };

      debugPrint('CREATE COMPANY PAYLOAD');
      debugPrint(jsonEncode(body));
      debugPrint('AUTH CONTEXT BEFORE CREATE COMPANY');
      debugPrint(
        jsonEncode({
          'userId': current.id,
          'email': current.email,
          'role': current.role,
          'company': current.companyId,
          'active': current.active,
          'tokenValid': _pb.authStore.isValid,
          'tokenPrefix': _pb.authStore.token.isEmpty
              ? ''
              : _pb.authStore.token.substring(0, 12),
        }),
      );

      final company = await _pb.collection('companies').create(
            body: body,
          );

      debugPrint('CREATE COMPANY RESPONSE');
      debugPrint(jsonEncode(company.toJson()));

      final updatedUser = await _pb.collection('users').update(
        current.id,
        body: {
          'company': company.id,
          'role': 'owner',
          'active': true,
        },
      );

      _pb.authStore.save(_pb.authStore.token, updatedUser);

      final refreshed = await _pb.collection('users').authRefresh();
      final refreshedRecord = refreshed.record ?? updatedUser;

      _pb.authStore.save(_pb.authStore.token, refreshedRecord);
      return AppUser.fromRecord(refreshedRecord);
    } on ClientException catch (error) {
      debugPrint('CREATE COMPANY ERROR');
      debugPrint(
        jsonEncode({
          'statusCode': error.statusCode,
          'message': error.response['message'],
          'data': error.response['data'],
          'raw': error.response,
        }),
      );
      throw AppException(
        _friendlyMessage(error, 'Não foi possível criar seu mercadinho.'),
      );
    }
  }

  void logout() => _pb.authStore.clear();

  String _friendlyMessage(ClientException error, String fallback) {
    if (error.statusCode == 400) return 'Confira os dados informados.';
    if (error.statusCode == 401) return 'E-mail ou senha inválidos.';
    if (error.statusCode == 403) {
      return 'Você não tem permissão para essa ação.';
    }
    return fallback;
  }
}
