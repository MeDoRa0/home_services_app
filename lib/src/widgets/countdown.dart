import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../requests/arrival_window_field.dart';

/// Builds again every second with the time that is left, which ends at zero.
class Countdown extends ConsumerStatefulWidget {
  const Countdown({
    super.key,
    required this.until,
    this.longest,
    required this.builder,
  });

  final DateTime until;

  /// The most that can be left. Needed when [until] comes from the server,
  /// because the clock of the phone can be behind.
  final Duration? longest;
  final Widget Function(Duration left) builder;

  @override
  ConsumerState<Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<Countdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(ref.watch(clockProvider)());
    final longest = widget.longest;
    return widget.builder(switch (left) {
      Duration(isNegative: true) => Duration.zero,
      _ when longest != null && left > longest => longest,
      _ => left,
    });
  }
}

/// For example `1:05`.
String formatCountdown(Duration left) =>
    '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}';
