import 'package:flutter/material.dart';

import '../theme.dart';

/// اختيار حجم خط بالنقطة مثل Word: رقم ظاهر مع − و+ وأرقام جاهزة.
class PtPicker extends StatelessWidget {
  const PtPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 6,
    this.max = 20,
    this.presets = const [8, 9, 10, 11, 12, 14, 16, 18, 20],
  });

  final double value;
  final double min;
  final double max;
  final List<int> presets;
  final ValueChanged<double> onChanged;

  String _fmt(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

  void _set(double v) => onChanged(v.clamp(min, max).toDouble());

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IconButton(
            onPressed: () => _set(value.ceilToDouble() - 1),
            icon: const Icon(Icons.remove_circle_outline)),
        Text(_fmt(value),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        IconButton(
            onPressed: () => _set(value.floorToDouble() + 1),
            icon: const Icon(Icons.add_circle_outline)),
      ]),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final n in presets)
          ChoiceChip(
            label: Text('$n',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            selected: (value - n).abs() < 0.26,
            selectedColor: kTealBg,
            onSelected: (_) => _set(n.toDouble()),
          ),
      ]),
    ]);
  }
}
