// В Flutter 3.47+ material.dart перенесён в отдельный пакет material_ui,
// но по условию задания сторонние пакеты в pubspec.yaml не используются.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'fuel_record.dart';

/// Главный экран приложения «Трекер топлива».
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Список заправок хранится в памяти (начинаем учёт с нуля).
  final List<FuelRecord> _records = [];

  // Агрегированная статистика для верхней карточки.
  double? _avgConsumption;
  double _totalSpent = 0;
  double? _avgCostPerKm;

  /// Загружает 4 демонстрационные записи и пересчитывает статистику.
  void _loadSampleData() {
    setState(() {
      _records
        ..clear()
        ..addAll(_createInitialRecords());
      _recalculateStats();
    });
  }

  /// Удаляет одну заправку и сразу пересчитывает расход и статистику.
  void _deleteRecord(FuelRecord record) {
    setState(() {
      _records.remove(record);
      _recalculateStats();
    });
  }

  /// Показывает диалог подтверждения и полностью очищает историю заправок.
  void _confirmClearAll() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Очистка истории'),
          content: const Text('Очистить всю историю заправок?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  _records.clear();
                  _recalculateStats();
                });
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Очистить'),
            ),
          ],
        );
      },
    );
  }

  /// Создаёт 4 стартовые записи для демонстрации расчёта с неполным баком.
  List<FuelRecord> _createInitialRecords() {
    final now = DateTime.now();
    return [
      FuelRecord(
        date: now.subtract(const Duration(days: 21)),
        odometer: 100000,
        liters: 42,
        pricePerLiter: 58.5,
        isFullTank: true,
      ),
      FuelRecord(
        date: now.subtract(const Duration(days: 14)),
        odometer: 100220,
        liters: 15,
        pricePerLiter: 59.0,
        isFullTank: false,
      ),
      FuelRecord(
        date: now.subtract(const Duration(days: 7)),
        odometer: 100600,
        liters: 36,
        pricePerLiter: 58.8,
        isFullTank: true,
      ),
      FuelRecord(
        date: now.subtract(const Duration(days: 2)),
        odometer: 101100,
        liters: 41,
        pricePerLiter: 59.2,
        isFullTank: true,
      ),
    ];
  }

  /// Пересчитывает расход топлива для каждой заправки и общую статистику.
  void _recalculateStats() {
    // 1. Сортируем записи по возрастанию пробега на одометре.
    _records.sort((a, b) => a.odometer.compareTo(b.odometer));

    // 2. Переменные для прохода по отрезкам между полными баками.
    double? lastFullOdometer;
    double litersBucket = 0;
    double costBucket = 0;

    double completedLiters = 0;
    double completedDistance = 0;
    double completedCost = 0;
    double totalSpent = 0;

    for (final record in _records) {
      totalSpent += record.totalCost;

      // 3. Пока не встретили первый полный бак — ищем «Точку отсчёта».
      if (lastFullOdometer == null) {
        if (record.isFullTank) {
          lastFullOdometer = record.odometer;
          litersBucket = 0;
          costBucket = 0;
        }
        record.consumption = null;
        continue;
      }

      // 4. Накапливаем залитое топливо и траты после предыдущего полного бака.
      litersBucket += record.liters;
      costBucket += record.totalCost;

      if (record.isFullTank) {
        final distance = record.odometer - lastFullOdometer;
        if (distance > 0) {
          record.consumption = (litersBucket / distance) * 100;
          completedLiters += litersBucket;
          completedDistance += distance;
          completedCost += costBucket;
        } else {
          record.consumption = null;
        }
        // Начинаем новый отрезок от текущего полного бака.
        lastFullOdometer = record.odometer;
        litersBucket = 0;
        costBucket = 0;
      } else {
        // Для неполного бака расход пока неизвестен — ждём следующий полный бак.
        record.consumption = null;
      }
    }

    // 5. Итоговая статистика для верхней карточки.
    _totalSpent = totalSpent;
    if (completedDistance > 0) {
      _avgConsumption = (completedLiters / completedDistance) * 100;
      _avgCostPerKm = completedCost / completedDistance;
    } else {
      _avgConsumption = null;
      _avgCostPerKm = null;
    }
  }

  /// Открывает модальное окно добавления новой заправки.
  void _openAddRecordSheet() {
    final double? maxOdometer =
        _records.isEmpty ? null : _records.last.odometer;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _AddFuelRecordSheet(
          maxOdometer: maxOdometer,
          onSave: (newRecord) {
            setState(() {
              _records.add(newRecord);
              _recalculateStats();
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Трекер топлива'),
        centerTitle: false,
        actions: [
          if (_records.isNotEmpty)
            IconButton(
              onPressed: _confirmClearAll,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Очистить историю',
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSummaryCard(context),
          if (_records.isNotEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'История заправок',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: _records.isEmpty
                ? _buildEmptyState(context)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: _records.length,
                    itemBuilder: (context, index) {
                      // Отображаем записи в обратном порядке (свежие сверху).
                      final record = _records[_records.length - 1 - index];
                      return _buildRecordCard(context, record);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddRecordSheet,
        tooltip: 'Добавить заправку',
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Заглушка для пустого списка с кнопкой загрузки демо-данных.
  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_gas_station_outlined,
              size: 48,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Заправок пока нет. Нажмите +, чтобы добавить первую',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _loadSampleData,
              child: const Text('Загрузить тестовый пример'),
            ),
          ],
        ),
      ),
    );
  }

  /// Верхняя карточка с 3 показателями общей статистики.
  Widget _buildSummaryCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final avgConsumptionText = _avgConsumption != null
        ? '${_avgConsumption!.toStringAsFixed(1)} л/100 км'
        : '—';
    final totalSpentText = _records.isEmpty
        ? '—'
        : '${_formatNumber(_totalSpent, decimals: 0)} ₽';
    final avgCostPerKmText = _avgCostPerKm != null
        ? '${_avgCostPerKm!.toStringAsFixed(2)} ₽/км'
        : '—';

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Row(
          children: [
            _buildStatItem(
              context,
              label: 'Средний расход',
              value: avgConsumptionText,
              highlight: true,
            ),
            _buildStatDivider(colorScheme),
            _buildStatItem(
              context,
              label: 'Всего потрачено',
              value: totalSpentText,
            ),
            _buildStatDivider(colorScheme),
            _buildStatItem(
              context,
              label: 'Цена 1 км',
              value: avgCostPerKmText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatDivider(ColorScheme colorScheme) {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: colorScheme.outlineVariant,
    );
  }

  Widget _buildStatItem(
    BuildContext context, {
    required String label,
    required String value,
    bool highlight = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: highlight ? colorScheme.primary : colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Карточка одной заправки в списке истории.
  Widget _buildRecordCard(BuildContext context, FuelRecord record) {
    final colorScheme = Theme.of(context).colorScheme;

    final badgeBackground =
        record.isFullTank ? Colors.teal.shade50 : Colors.orange.shade50;
    final badgeForeground =
        record.isFullTank ? Colors.teal.shade800 : Colors.orange.shade800;
    final badgeText = record.isFullTank ? 'Полный бак' : 'Неполный бак';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _formatDate(record.date),
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: badgeForeground,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_formatSmartNumber(record.odometer)} км',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_formatSmartNumber(record.liters)} л • '
                    '${_formatNumber(record.totalCost, decimals: 2)} ₽ '
                    '(${_formatSmartNumber(record.pricePerLiter)} ₽/л)',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _buildConsumptionInfo(context, record),
            const SizedBox(width: 4),
            IconButton(
              onPressed: () => _deleteRecord(record),
              icon: const Icon(Icons.close, size: 18),
              tooltip: 'Удалить запись',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  /// Правая часть карточки: крупный расход либо статус записи.
  Widget _buildConsumptionInfo(BuildContext context, FuelRecord record) {
    final colorScheme = Theme.of(context).colorScheme;

    if (record.consumption != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            record.consumption!.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: colorScheme.primary,
            ),
          ),
          Text(
            'л/100 км',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final statusText = record.isFullTank ? 'Точка отсчёта' : 'Неполный бак';
    return Text(
      statusText,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Модальная форма добавления новой заправки.
class _AddFuelRecordSheet extends StatefulWidget {
  final double? maxOdometer;
  final void Function(FuelRecord record) onSave;

  const _AddFuelRecordSheet({
    required this.maxOdometer,
    required this.onSave,
  });

  @override
  State<_AddFuelRecordSheet> createState() => _AddFuelRecordSheetState();
}

class _AddFuelRecordSheetState extends State<_AddFuelRecordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _odometerController = TextEditingController();
  final _litersController = TextEditingController();
  final _priceController = TextEditingController();
  bool _isFullTank = true;

  @override
  void dispose() {
    _odometerController.dispose();
    _litersController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// Проверяет и сохраняет новую запись о заправке.
  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final odometer = _parseDouble(_odometerController.text)!;
    final liters = _parseDouble(_litersController.text)!;
    final price = _parseDouble(_priceController.text)!;

    final newRecord = FuelRecord(
      date: DateTime.now(),
      odometer: odometer,
      liters: liters,
      pricePerLiter: price,
      isFullTank: _isFullTank,
    );

    widget.onSave(newRecord);
    Navigator.of(context).pop();
  }

  /// Валидация положительного числа для полей формы.
  String? _validatePositiveNumber(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Заполните поле «$fieldName»';
    }
    final parsed = _parseDouble(value);
    if (parsed == null || parsed <= 0) {
      return 'Введите число больше 0';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Новая заправка',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _odometerController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Пробег на одометре (км)',
                hintText: widget.maxOdometer != null
                    ? 'Больше ${_formatSmartNumber(widget.maxOdometer!)}'
                    : 'Например, 101500',
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                final baseError = _validatePositiveNumber(value, 'Пробег');
                if (baseError != null) {
                  return baseError;
                }
                final parsed = _parseDouble(value!)!;
                if (widget.maxOdometer != null &&
                    parsed <= widget.maxOdometer!) {
                  return 'Пробег должен быть больше '
                      '${_formatSmartNumber(widget.maxOdometer!)} км';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _litersController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Залито топлива (л)',
                hintText: 'Например, 40',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _validatePositiveNumber(value, 'Залито топлива'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Цена за литр (₽)',
                hintText: 'Например, 59.5',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _validatePositiveNumber(value, 'Цена за литр'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Полный бак'),
              subtitle: const Text(
                'Для точного расчёта расхода на завершённом отрезке',
              ),
              value: _isFullTank,
              onChanged: (value) {
                setState(() {
                  _isFullTank = value;
                });
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Сохранить заправку'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Заменяет запятую на точку и преобразует строку в double.
double? _parseDouble(String text) {
  return double.tryParse(text.trim().replaceAll(',', '.'));
}

/// Форматирует дату вручную в вид ДД.ММ.ГГГГ без сторонних пакетов.
String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = date.year.toString();
  return '$day.$month.$year';
}

/// Форматирует число с пробелами между тысячами и заданным числом знаков.
String _formatNumber(double value, {int decimals = 0}) {
  final parts = value.toStringAsFixed(decimals).split('.');
  final intPart = parts[0];
  final buffer = StringBuffer();

  for (var i = 0; i < intPart.length; i++) {
    final posFromRight = intPart.length - i;
    if (i > 0 && posFromRight % 3 == 0 && intPart[i - 1] != '-') {
      buffer.write(' ');
    }
    buffer.write(intPart[i]);
  }

  if (decimals > 0 && parts.length > 1) {
    buffer.write('.');
    buffer.write(parts[1]);
  }
  return buffer.toString();
}

/// Форматирует целое число без «.0», а дробное — с 1 знаком после точки.
String _formatSmartNumber(double value) {
  if (value == value.roundToDouble()) {
    return _formatNumber(value, decimals: 0);
  }
  return _formatNumber(value, decimals: 1);
}
