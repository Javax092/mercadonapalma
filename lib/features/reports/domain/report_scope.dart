import '../../../shared/models/stock_movement.dart';

const recentReportLimit = 20;

class ReportScope {
  ReportScope(
    List<StockMovement> source, {
    this.limit = recentReportLimit,
  }) : movements = List.unmodifiable(source.take(limit));

  final int limit;
  final List<StockMovement> movements;

  int get recordCount => movements.length;
  int get distinctProductCount =>
      movements.map((movement) => movement.productId).toSet().length;
  bool get isEmpty => movements.isEmpty;

  String get periodLabel {
    if (movements.isEmpty) return 'Sem movimentações no recorte recente';
    final dates = movements.map((item) => _toManaus(item.created)).toList()
      ..sort();
    final start = dates.first;
    final end = dates.last;
    if (_sameDay(start, end)) {
      return '${_date(start)}, ${_time(start)}–${_time(end)} '
          '(America/Manaus)';
    }
    return '${_date(start)} ${_time(start)}–${_date(end)} ${_time(end)} '
        '(America/Manaus)';
  }

  String get disclosure =>
      'Recorte das últimas $recordCount movimentações carregadas '
      '(limite de $limit). Não representa o histórico completo.';
}

DateTime _toManaus(DateTime value) =>
    value.toUtc().subtract(const Duration(hours: 4));

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _date(DateTime value) =>
    '${_two(value.day)}/${_two(value.month)}/${value.year}';
String _time(DateTime value) => '${_two(value.hour)}:${_two(value.minute)}';
String _two(int value) => value.toString().padLeft(2, '0');
