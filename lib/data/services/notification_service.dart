import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/recurring_bill_model.dart';
import '../../ui/core/utils/formatters.dart';

class StyledBillAlert {
  const StyledBillAlert({
    required this.billId,
    required this.title,
    required this.body,
    required this.amountText,
    required this.countdownLabel,
    required this.accentColor,
    required this.isUrgent,
  });

  final int billId;
  final String title;
  final String body;
  final String amountText;
  final String countdownLabel;
  final Color accentColor;
  final bool isUrgent;
}

/// Handles Android/iOS styled local notifications for recurring bills
/// AND emits in-app Cyber-Neko styled HUD alerts so users can test & see them on all platforms.
class NekoNotificationService {
  NekoNotificationService._();
  static final NekoNotificationService instance = NekoNotificationService._();

  static const String _channelId = 'nekozeni_bills_cyber_v1';
  static const String _channelName = 'NekoZeni Tagihan Rutin';
  static const String _channelDesc =
      'Peringatan jatuh tempo tagihan & langganan bergaya Cyber-Neko';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final StreamController<StyledBillAlert> _inAppAlerts =
      StreamController<StyledBillAlert>.broadcast();
  final StreamController<int> _markPaidActionStream =
      StreamController<int>.broadcast();

  bool _initialized = false;
  bool _nativePluginAvailable = false;

  Stream<StyledBillAlert> get inAppAlerts => _inAppAlerts.stream;
  Stream<int> get markPaidActionStream => _markPaidActionStream.stream;

  bool get _supportsNativePlugin =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {
      // Fallback to UTC if timezone database lookup fails
    }

    if (!_supportsNativePlugin) return;

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
        onDidReceiveNotificationResponse: (response) {
          if (response.actionId == 'mark_paid' && response.payload != null) {
            final billId = int.tryParse(response.payload!);
            if (billId != null) {
              _markPaidActionStream.add(billId);
            }
          }
        },
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      _nativePluginAvailable = true;
    } catch (_) {
      // Gracefully fall back to in-app styled HUD notifications in headless tests/unsupported hosts
      _nativePluginAvailable = false;
    }
  }

  /// Builds the Cyber-Neko styled alert content & accent color based on urgency.
  StyledBillAlert buildStyledAlert(RecurringBill bill, {int? overrideDays}) {
    final days = overrideDays ?? bill.daysUntilDue();
    final amountText = NekoFormatters.rupiah(bill.amount);
    final countdown = NekoFormatters.dueCountdown(days);

    late final Color accentColor;
    late final String title;
    late final String body;
    var isUrgent = false;

    if (days < 0) {
      accentColor = const Color(0xFFFF453A);
      isUrgent = true;
      title = '🚨 [ALERT] ${bill.title} Terlambat!';
      body =
          'Meow! Tagihan $amountText sudah lewat ${days.abs()} hari. Segera tandai lunas agar catatan & Rank tetap akurat, Master!';
    } else if (days == 0) {
      accentColor = const Color(0xFFFF7A00);
      isUrgent = true;
      title = '⚡ [HARI INI] ${bill.title} Jatuh Tempo!';
      body =
          'Cyber-Neko siaga! Tagihan $amountText jatuh tempo hari ini. Tap "Tandai Lunas" untuk otomatis mencatat pengeluaran~';
    } else if (days == 1) {
      accentColor = const Color(0xFFFFA033);
      isUrgent = true;
      title = '🐾 [BESOK] Pengingat ${bill.title}';
      body =
          'Siap-siap, Master! Tagihan $amountText jatuh tempo besok (${NekoFormatters.shortDate(bill.nextDueDate)}). Pastikan saldo aman~';
    } else {
      accentColor = const Color(0xFFFFA033);
      title = '🐱 [H-$days] Jadwal ${bill.title}';
      body =
          'Pengingat awal: $amountText akan jatuh tempo pada ${NekoFormatters.shortDate(bill.nextDueDate)}.';
    }

    return StyledBillAlert(
      billId: bill.id,
      title: title,
      body: body,
      amountText: amountText,
      countdownLabel: countdown,
      accentColor: accentColor,
      isUrgent: isUrgent,
    );
  }

  /// Schedules styled notifications for all configured H-offsets (e.g., H-3, H-1, H-0) of a bill.
  Future<void> scheduleBillReminders(RecurringBill bill) async {
    await initialize();
    await cancelBillReminders(bill.id);
    if (!bill.isActive || !_nativePluginAvailable) return;

    final timeParts = bill.remindTime.split(':');
    final hour = int.tryParse(timeParts.first) ?? 9;
    final minute = timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 0) : 0;

    for (final offset in bill.remindOffsets) {
      final scheduledDate = DateTime(
        bill.nextDueDate.year,
        bill.nextDueDate.month,
        bill.nextDueDate.day,
        hour,
        minute,
      ).subtract(Duration(days: offset));

      if (scheduledDate.isBefore(DateTime.now())) continue;

      final alert = buildStyledAlert(bill, overrideDays: offset);
      final notifId = _notifIdFor(bill.id, offset);

      await _plugin.zonedSchedule(
        id: notifId,
        title: alert.title,
        body: alert.body,
        scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
        notificationDetails: _buildStyledNotificationDetails(alert),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: bill.id.toString(),
      );
    }
  }

  /// Triggers an immediate Cyber-Neko styled notification (native on Android/iOS + HUD banner in-app).
  Future<void> triggerInstantStyledPreview(RecurringBill bill) async {
    final alert = buildStyledAlert(bill);
    _inAppAlerts.add(alert);

    await initialize();
    if (_nativePluginAvailable) {
      await _plugin.show(
        id: 90000 + bill.id,
        title: alert.title,
        body: alert.body,
        notificationDetails: _buildStyledNotificationDetails(alert),
        payload: bill.id.toString(),
      );
    }
  }

  Future<void> cancelBillReminders(int billId) async {
    if (!_nativePluginAvailable) return;
    for (final offset in const [0, 1, 2, 3, 5, 7]) {
      await _plugin.cancel(id: _notifIdFor(billId, offset));
    }
  }

  NotificationDetails _buildStyledNotificationDetails(StyledBillAlert alert) {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      color: alert.accentColor,
      colorized: true,
      subText: 'NekoZeni • ${alert.countdownLabel}',
      category: AndroidNotificationCategory.reminder,
      styleInformation: BigTextStyleInformation(
        alert.body,
        contentTitle: alert.title,
        summaryText: 'Cyber-Neko Alert • ${alert.amountText}',
      ),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'mark_paid',
          '✔ Tandai Lunas',
          showsUserInterface: true,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'snooze_1h',
          '⏰ Nanti Saja',
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  int _notifIdFor(int billId, int offset) => (billId * 100) + offset;
}
