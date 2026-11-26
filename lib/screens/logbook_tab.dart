import 'package:flutter/material.dart';
import '../services/api_client.dart';

class LogbookTab extends StatelessWidget {
  final Map<String, dynamic> logsData;
  final Future<void> Function() onRefresh;

  const LogbookTab({super.key, required this.logsData, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final todayLog = logsData['todayLog'] as Map<String, dynamic>?;
    final targets = (logsData['targets'] as Map<String, dynamic>?) ?? {};
    final waterTarget = (targets['dailyWaterMl'] as num?)?.toInt() ?? 1800;
    final waterActual = (todayLog?['waterMl'] as num?)?.toInt() ?? 0;
    final meals = (todayLog?['meals'] as List?) ?? [];
    final recentLogs = (logsData['recentLogs'] as List?) ?? [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Hidratación de hoy (${logsData['todayKey'] ?? ''})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            title: Text('$waterActual / $waterTarget ml'),
            subtitle: const Text('Puedes restar o reiniciar si te equivocaste'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: waterActual == 0
                      ? null
                      : () async {
                          await ApiClient().postDailyLogAction({
                            'action': 'add-water',
                            'deltaMl': -150,
                          });
                          await onRefresh();
                        },
                  child: const Text('-150 ml'),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFA84638)),
                  onPressed: waterActual == 0
                      ? null
                      : () async {
                          await ApiClient().postDailyLogAction({
                            'action': 'add-water',
                            'waterMl': 0,
                          });
                          await onRefresh();
                        },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Ingestas de hoy (${logsData['todayKey'] ?? ''})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (meals.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Aún no hay ingestas registradas hoy.'),
            ),
          )
        else
          ...meals.asMap().entries.map((entry) {
            final idx = entry.key;
            final meal = entry.value as Map<String, dynamic>;
            return Card(
              child: ListTile(
                title: Text(meal['food']?.toString() ?? ''),
                subtitle: Text(
                  '${meal['type']} · ${meal['proteinGrams'] ?? 0} g prot · ${meal['volumeMl'] ?? 0} ml',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFA84638)),
                  onPressed: () async {
                    await ApiClient().postDailyLogAction({
                      'action': 'delete-meal',
                      'mealIndex': idx,
                    });
                    await onRefresh();
                  },
                ),
              ),
            );
          }),
        const SizedBox(height: 18),
        const Text(
          'Historial reciente',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...recentLogs.map((item) {
          final log = item as Map<String, dynamic>;
          return Card(
            child: ListTile(
              title: Text(log['dateKey']?.toString() ?? ''),
              subtitle: Text(
                'Proteína: ${log['proteinGrams'] ?? 0} g · Agua: ${log['waterMl'] ?? 0} ml',
              ),
              trailing: log['weightKg'] != null ? Text('${log['weightKg']} kg') : null,
            ),
          );
        }),
      ],
    );
  }
}
