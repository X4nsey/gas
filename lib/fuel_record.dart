/// Модель одной записи о заправке автомобиля.
class FuelRecord {
  /// Дата и время заправки.
  final DateTime date;

  /// Показание одометра на момент заправки (км).
  final double odometer;

  /// Количество залитого топлива (л).
  final double liters;

  /// Стоимость одного литра топлива (₽).
  final double pricePerLiter;

  /// Признак заправки до полного бака.
  final bool isFullTank;

  /// Вычисленный расход топлива (л/100 км).
  /// Равен null для точки отсчёта и для неполных заправок.
  double? consumption;

  FuelRecord({
    required this.date,
    required this.odometer,
    required this.liters,
    required this.pricePerLiter,
    required this.isFullTank,
    this.consumption,
  });

  /// Общая стоимость данной заправки (₽).
  double get totalCost => liters * pricePerLiter;
}
