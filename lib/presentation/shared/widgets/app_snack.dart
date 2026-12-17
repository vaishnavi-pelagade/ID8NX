import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Short status messages ("Saved", "You're offline").
///
/// Uses Flutter's own [ScaffoldMessenger] rather than GetX snackbars. A
/// Material snackbar sits inside the page's Scaffold, so the "Log visit"
/// button moves up above it and stays tappable. A GetX snackbar is drawn on
/// top of the whole app and would cover the button for its full duration,
/// blocking an agent who logs shops back to back.
abstract final class AppSnack {
  static void show(String message, {IconData? icon}) {
    final context = Get.context;
    if (context == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              if (icon != null) ...[Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 12)],
              Expanded(
                child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          duration: const Duration(seconds: 3),
        ),
      );
  }
}
