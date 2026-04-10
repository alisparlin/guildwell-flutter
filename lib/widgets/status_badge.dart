import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;

  const StatusBadge({super.key, required this.status, this.label});

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();
    Color bg;
    Color fg;
    String text = label ?? status;

    if (lower == 'approved' || lower == 'active' || lower == 'completed') {
      bg = const Color(0xFF16DBBE).withOpacity(0.15);
      fg = const Color(0xFF16DBBE);
    } else if (lower == 'pending' || lower == 'in_progress' || lower == 'processing') {
      bg = const Color(0xFFF5A623).withOpacity(0.15);
      fg = const Color(0xFFF5A623);
    } else if (lower == 'rejected' || lower == 'failed' || lower == 'blocked') {
      bg = Colors.red.withOpacity(0.15);
      fg = Colors.red.shade400;
    } else if (lower == 'not_started' || lower == 'inactive') {
      bg = Colors.white.withOpacity(0.06);
      fg = Colors.white54;
      if (label == null) text = 'Not started';
    } else {
      bg = Colors.white.withOpacity(0.08);
      fg = Colors.white70;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
