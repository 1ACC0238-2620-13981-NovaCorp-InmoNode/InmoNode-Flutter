import 'package:flutter/material.dart';

/// A scrolling page column as wide as the catalog and the simulator, centered on wide screens (Web).
class ReadingList extends StatelessWidget {
  static const double maxWidth = 960;

  final List<Widget> children;

  const ReadingList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: ListView(padding: const EdgeInsets.all(24), children: children),
      ),
    );
  }
}
