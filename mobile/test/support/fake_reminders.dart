import 'package:flutter/material.dart';
import 'package:learnerd/core/services/reminders.dart';

/// A stand-in for device notifications: records what would be scheduled.
class FakeReminders implements Reminders {
  FakeReminders({this.result = ReminderResult.scheduled});

  ReminderResult result;
  TimeOfDay? scheduledAt;
  String? title;
  String? body;
  var disabled = 0;
  var settingsOpened = 0;

  @override
  Future<ReminderResult> enable(TimeOfDay time, {required String title, required String body}) async {
    if (result == ReminderResult.scheduled) {
      scheduledAt = time;
      this.title = title;
      this.body = body;
    }
    return result;
  }

  @override
  Future<void> disable() async {
    scheduledAt = null;
    disabled++;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<String?> timezone() async => 'Asia/Dhaka';
}
