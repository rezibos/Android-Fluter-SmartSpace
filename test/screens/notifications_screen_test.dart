import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/app_notification.dart';
import 'package:witdget/screens/detail_screens.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  testWidgets(
    'shows rain and removes notifications swiped in either direction',
    (tester) async {
      final notifications = ValueNotifier<List<AppNotification>>([
        AppNotification(
          id: 'rain-1',
          type: AppNotificationType.rain,
          createdAt: DateTime(2026, 12, 4, 15),
        ),
        AppNotification(
          id: 'offline-1',
          type: AppNotificationType.hubOffline,
          createdAt: DateTime(2026, 12, 4, 14),
        ),
      ]);
      addTearDown(notifications.dispose);

      void dismiss(String id) {
        notifications.value = notifications.value
            .where((item) => item.id != id)
            .toList();
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: SpaceTheme.build(SpaceThemeMode.monochrome),
          home: NotificationsScreen(
            notificationsListenable: notifications,
            onDismissed: dismiss,
          ),
        ),
      );

      expect(find.text('Hujan terdeteksi'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('notification-rain-1')),
        const Offset(-60, 0),
      );
      await tester.pump();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('notification-rain-1')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hujan terdeteksi'), findsNothing);

      await tester.drag(
        find.byKey(const ValueKey('notification-offline-1')),
        const Offset(500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('ESP32 tidak terhubung'), findsNothing);
      final emptyMessage = find.text('Belum ada notifikasi');
      expect(emptyMessage, findsOneWidget);
      final emptyContent = find.byKey(
        const ValueKey('empty-notifications-content'),
      );
      expect(
        (tester.getCenter(emptyContent).dy -
                tester.getCenter(find.byType(Scaffold)).dy)
            .abs(),
        lessThan(60),
      );
    },
  );
}
