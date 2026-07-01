class DashboardSummary {
  const DashboardSummary({
    required this.totalProducts,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.movementsToday,
    required this.estimatedStockValue,
  });

  final int totalProducts;
  final int lowStockProducts;
  final int outOfStockProducts;
  final int movementsToday;
  final double estimatedStockValue;
}
