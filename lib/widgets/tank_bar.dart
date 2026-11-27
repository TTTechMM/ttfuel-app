import 'package:flutter/material.dart';

import '../features/home/home_data.dart';
import '../formatting.dart';
import '../l10n/l10n.dart';

/// A fuel tank's name and fuel type over a fill bar of its stock against
/// its capacity, both in liters. Home's stock and station detail share it.
class TankBar extends StatelessWidget {
  const TankBar(this.tank, {super.key});

  final TankStock tank;

  @override
  Widget build(BuildContext context) {
    final stock =
        '${formatLiters(tank.currentAmount)} / ${formatLiters(tank.capacity)}';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(tank.name)),
              Text(context.l10n.fuelTypeLabel(tank.fuelType)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: tank.fill,
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
          ),
          const SizedBox(height: 4),
          Text(stock, textAlign: TextAlign.end),
        ],
      ),
    );
  }
}
