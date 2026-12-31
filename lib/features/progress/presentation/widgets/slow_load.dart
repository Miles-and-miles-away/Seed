import 'dart:async';

import 'package:flutter/material.dart';

/// Tells [builder] when a load is slow enough to need a sign, so a quick
/// load shows none.
class SlowLoad extends StatefulWidget {
  const SlowLoad({required this.builder, super.key});

  final Widget Function(BuildContext context, {required bool slow}) builder;

  static const delay = Duration(seconds: 1);

  @override
  State<SlowLoad> createState() => _SlowLoadState();
}

class _SlowLoadState extends State<SlowLoad> {
  late final Timer _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SlowLoad.delay, () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, slow: _slow);
}
