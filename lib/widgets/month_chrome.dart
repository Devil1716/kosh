import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Column(
            children: [
              Text(
                DateFormat('MMMM y').format(month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(
                'Your month at a glance',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}

class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.month, required this.activeDays});

  final DateTime month;
  final Set<int> activeDays;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final last = DateTime(month.year, month.month + 1, 0).day;
    final start = (today.year == month.year && today.month == month.month)
        ? (today.day - 6).clamp(1, last)
        : (last - 6).clamp(1, last);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: last - start + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = start + index;
          final date = DateTime(month.year, month.month, day);
          final active = activeDays.contains(day);
          final isToday =
              today.year == date.year &&
              today.month == date.month &&
              today.day == date.day;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 52,
            decoration: BoxDecoration(
              color: isToday ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('E').format(date),
                  style: TextStyle(
                    fontSize: 11,
                    color: isToday ? scheme.onPrimary : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$day',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isToday ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Badge(
                  isLabelVisible: active,
                  smallSize: 8,
                  backgroundColor: isToday ? scheme.onPrimary : scheme.tertiary,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class RecentRibbon extends StatelessWidget {
  const RecentRibbon({super.key, required this.notes});

  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: notes.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          return InputChip(
            visualDensity: VisualDensity.compact,
            avatar: const Icon(Icons.history, size: 16),
            label: Text(notes[index]),
            onPressed: () {},
          );
        },
      ),
    );
  }
}
