enum AppNotificationType { gas, rain, hubOffline }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
  });

  final String id;
  final AppNotificationType type;
  final DateTime createdAt;
}
