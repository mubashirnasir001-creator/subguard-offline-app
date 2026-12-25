import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'model.dart';

final _plugin = FlutterLocalNotificationsPlugin();

Future<void> initAlerts() async {
  await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  await _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
}

/// Rebuilds every alert: 48h and 6h before the next dates of each item.
Future<void> scheduleAlerts(List<Sub> subs) async {
  await _plugin.cancelAll();
  final jobs = <(DateTime, Sub, int)>[];
  for (final s in subs) {
    for (final due in s.upcoming(3)) {
      for (final hours in [48, 6]) {
        final at = due.subtract(Duration(hours: hours));
        if (at.isAfter(DateTime.now())) jobs.add((at, s, hours));
      }
    }
  }
  // Android caps pending alarms (500), so keep the soonest.
  jobs.sort((a, b) => a.$1.compareTo(b.$1));
  var id = 0;
  for (final (at, s, hours) in jobs.take(400)) {
    await _plugin.zonedSchedule(
      id++,
      '${s.name}: ${s.trial ? "free trial ends" : "renews"} in $hours hours',
      '${s.currency} ${s.price.toStringAsFixed(2)} · ${s.cycle}',
      tz.TZDateTime.from(at, tz.UTC),
      const NotificationDetails(
          android: AndroidNotificationDetails('renewals', 'Renewal alerts',
              importance: Importance.high, priority: Priority.high)),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
