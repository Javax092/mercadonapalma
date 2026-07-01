import 'package:intl/intl.dart';

final currencyFormatter = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: 'R\$',
);

final dateTimeFormatter = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');
