// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker/main.dart';

void main() {
  testWidgets('Пустой старт, загрузка примера, удаление и валидация',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FuelTrackerApp());
    await tester.pumpAndSettle();

    // 1. Пустой старт: прочерки в карточке статистики, заглушка и нет корзины.
    expect(find.text('Трекер топлива'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(3));
    expect(
      find.text('Заправок пока нет. Нажмите +, чтобы добавить первую'),
      findsOneWidget,
    );
    expect(find.text('Загрузить тестовый пример'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsNothing);

    // 2. Добавление первой записи при пустом списке (любой пробег > 0).
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    var odometerField =
        find.widgetWithText(TextFormField, 'Пробег на одометре (км)');
    var litersField =
        find.widgetWithText(TextFormField, 'Залито топлива (л)');
    var priceField =
        find.widgetWithText(TextFormField, 'Цена за литр (₽)');

    await tester.enterText(odometerField, '0');
    await tester.enterText(litersField, '40');
    await tester.enterText(priceField, '58');
    await tester.tap(find.text('Сохранить заправку'));
    await tester.pumpAndSettle();
    expect(find.text('Введите число больше 0'), findsOneWidget);

    await tester.enterText(odometerField, '50000');
    await tester.tap(find.text('Сохранить заправку'));
    await tester.pumpAndSettle();

    expect(find.text('Точка отсчёта'), findsOneWidget);
    expect(find.text('2 320 ₽'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    // 3. Очистка всей истории через корзину в AppBar и диалог подтверждения.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Очистить всю историю заправок?'), findsOneWidget);

    await tester.tap(find.text('Очистить'));
    await tester.pumpAndSettle();

    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Загрузить тестовый пример'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsNothing);

    // 4. Загрузка тестового примера (4 демо-записи).
    await tester.tap(find.text('Загрузить тестовый пример'));
    await tester.pumpAndSettle();

    expect(find.text('8.4 л/100 км'), findsOneWidget);
    expect(find.text('7 886 ₽'), findsOneWidget);
    expect(find.text('4.94 ₽/км'), findsOneWidget);
    expect(find.text('8.2'), findsOneWidget);
    expect(find.text('8.5'), findsOneWidget);

    // 5. Удаление одной верхней записи (101 100 км -> расход 8.2) и пересчёт.
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    expect(find.text('8.2'), findsNothing);
    expect(find.text('8.5 л/100 км'), findsOneWidget);
    expect(find.text('5 459 ₽'), findsOneWidget);
    expect(find.text('5.00 ₽/км'), findsOneWidget);

    // 6. Валидация одометра при непустом списке и добавление с запятой.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    odometerField =
        find.widgetWithText(TextFormField, 'Пробег на одометре (км)');
    litersField =
        find.widgetWithText(TextFormField, 'Залито топлива (л)');
    priceField =
        find.widgetWithText(TextFormField, 'Цена за литр (₽)');

    await tester.enterText(odometerField, '100600');
    await tester.enterText(litersField, '41,0');
    await tester.enterText(priceField, '59,2');
    await tester.tap(find.text('Сохранить заправку'));
    await tester.pumpAndSettle();

    expect(
      find.text('Пробег должен быть больше 100 600 км'),
      findsOneWidget,
    );

    await tester.enterText(odometerField, '101100');
    await tester.tap(find.text('Сохранить заправку'));
    await tester.pumpAndSettle();

    expect(find.text('Новая заправка'), findsNothing);
    expect(find.text('8.2'), findsOneWidget);
    expect(find.text('8.4 л/100 км'), findsOneWidget);
  });
}
