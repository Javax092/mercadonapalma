import 'package:pocketbase/pocketbase.dart';

String friendlyApiError(
  ClientException error, {
  String fallback = 'Não foi possível concluir a operação.',
}) {
  final messages = <String>[];

  void collect(Object? value) {
    if (value is Map) {
      final message = value['message'];
      if (message is String && message.trim().isNotEmpty) {
        messages.add(message.trim());
      }
      for (final child in value.values) {
        if (child is Map || child is List) collect(child);
      }
    } else if (value is List) {
      for (final child in value) {
        collect(child);
      }
    }
  }

  collect(error.response);
  final specific = messages.where(
    (message) =>
        !message.toLowerCase().contains('failed to') &&
        !message.toLowerCase().contains('something went wrong'),
  );
  if (specific.isNotEmpty) return specific.first;

  return switch (error.statusCode) {
    400 => 'Confira os dados informados e tente novamente.',
    401 => 'Sua sessão expirou. Entre novamente.',
    403 => 'Você não tem permissão para esta ação.',
    404 => 'O registro solicitado não foi encontrado.',
    409 => 'Já existe um registro com esses dados.',
    429 => 'Muitas tentativas. Aguarde um momento e tente novamente.',
    _ => fallback,
  };
}
