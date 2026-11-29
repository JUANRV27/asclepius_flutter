import 'package:flutter/material.dart';
import '../services/api_client.dart';

class ExerciseTab extends StatefulWidget {
  final Map<String, dynamic> session;
  final Map<String, dynamic> logsData;
  final Future<void> Function() onRefresh;

  const ExerciseTab({
    super.key,
    required this.session,
    required this.logsData,
    required this.onRefresh,
  });

  @override
  State<ExerciseTab> createState() => _ExerciseTabState();
}

class _ExerciseTabState extends State<ExerciseTab> {
  final _minutesCtrl = TextEditingController(text: '20');
  bool _saving = false;

  Future<void> _toggle(bool completed) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final mins = int.tryParse(_minutesCtrl.text.trim()) ?? 20;
      await ApiClient().postDailyLogAction({
        'action': 'toggle-exercise',
        'completed': completed,
        'minutes': mins > 0 ? mins : 20,
      });
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = widget.session['exerciseUnlocked'] == true;
    final daysSince = widget.session['daysSinceSurgery'];
    final stats = (widget.logsData['exerciseStats'] as Map<String, dynamic>?) ?? {};
    final completedToday = stats['completedToday'] == true;
    final todayMinutes = (stats['todayMinutes'] as num?)?.toInt() ?? 0;
    final currentStreak = (stats['currentStreak'] as num?)?.toInt() ?? 0;
    final bestStreak = (stats['bestStreak'] as num?)?.toInt() ?? 0;
    final completedKeys = ((stats['completedDateKeys'] as List?) ?? []).map((e) => e.toString()).toSet();
    final badges = (stats['badges'] as List?) ?? [];
    final todayKey = widget.logsData['todayKey']?.toString() ?? DateTime.now().toIso8601String().substring(0, 10);

    DateTime baseDate;
    try {
      final parts = todayKey.split('-').map(int.parse).toList();
      baseDate = DateTime.utc(parts[0], parts[1], parts[2], 12);
    } catch (_) {
      baseDate = DateTime.now().toUtc();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Caminata diaria (20 min)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (!unlocked)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      daysSince != null
                          ? 'Se habilita en el día 8 postoperatorio. Estás en el día $daysSince; sigue priorizando reposo e hidratación.'
                          : 'Configura tu fecha de cirugía en Perfil para habilitar el seguimiento de ejercicio.',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF76532D)),
                    ),
                  )
                else ...[
                  const Text(
                    'Desde el día 8 post-op, realiza al menos 20 minutos de caminata suave diaria.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: _minutesCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Min',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _saving ? null : () => _toggle(!completedToday),
                          icon: Icon(completedToday ? Icons.check_circle : Icons.directions_walk),
                          label: Text(
                            completedToday
                                ? 'Completado ($todayMinutes min)'
                                : 'Completar caminata',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFF173F39),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RACHA ACTUAL',
                        style: TextStyle(fontSize: 10, color: Color(0xFFB7CBC5), letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$currentStreak días seguidos',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Mejor racha: $bestStreak días',
                        style: const TextStyle(fontSize: 12, color: Color(0xFFC4D6D1)),
                      ),
                    ],
                  ),
                ),
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFFD7F06C),
                  child: Icon(Icons.local_fire_department, color: Color(0xFF173F39), size: 28),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mini calendario (últimos 28 días)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: 28,
                  itemBuilder: (_, idx) {
                    final cellDate = baseDate.subtract(Duration(days: 27 - idx));
                    final cellKey = cellDate.toIso8601String().substring(0, 10);
                    final done = completedKeys.contains(cellKey);
                    final isToday = cellKey == todayKey;
                    return Container(
                      decoration: BoxDecoration(
                        color: done
                            ? const Color(0xFF1B6759)
                            : isToday
                                ? const Color(0xFFEEF4F1)
                                : const Color(0xFFFAFCFB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: done || isToday
                              ? const Color(0xFF173F39)
                              : const Color(0xFFE6ECE9),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${cellDate.day}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: done ? const Color(0xFFD7F06C) : const Color(0xFF172926),
                            ),
                          ),
                          if (done)
                            const Icon(Icons.check, size: 10, color: Color(0xFFD7F06C)),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Insignias de logro',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...badges.map((item) {
                  final b = item as Map<String, dynamic>;
                  final isUnlocked = b['unlocked'] == true;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor:
                          isUnlocked ? const Color(0xFFE7F5EE) : const Color(0xFFEEF2F0),
                      child: Icon(
                        isUnlocked ? Icons.emoji_events : Icons.lock_outline,
                        color: isUnlocked ? const Color(0xFF1B6759) : Colors.black45,
                      ),
                    ),
                    title: Text(
                      b['title']?.toString() ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isUnlocked ? const Color(0xFF173F39) : Colors.black45,
                      ),
                    ),
                    subtitle: Text(
                      b['subtitle']?.toString() ?? '',
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
