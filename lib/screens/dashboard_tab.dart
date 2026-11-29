import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../widgets/mascot_card.dart';

class DashboardTab extends StatelessWidget {
  final Map<String, dynamic> session;
  final Map<String, dynamic> logsData;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenAssistant;

  const DashboardTab({
    super.key,
    required this.session,
    required this.logsData,
    required this.onRefresh,
    required this.onOpenAssistant,
  });

  static const _supplementOptions = [
    {'value': 'multivitamínico', 'label': 'Multivitamínico bariátrico'},
    {'value': 'calcio', 'label': 'Citrato de calcio + Vit D'},
    {'value': 'hierro', 'label': 'Hierro (separado 2 h del calcio)'},
    {'value': 'vitamina-b12', 'label': 'Vitamina B12'},
    {'value': 'proteína', 'label': 'Módulo / batido proteico'},
  ];

  Future<void> _showAddMealDialog(BuildContext context) async {
    final foodCtrl = TextEditingController();
    final volCtrl = TextEditingController(text: '120');
    final protCtrl = TextEditingController(text: '18');
    String mealType = 'almuerzo';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar ingesta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: mealType,
              items: const [
                DropdownMenuItem(value: 'desayuno', child: Text('Desayuno')),
                DropdownMenuItem(value: 'media-mañana', child: Text('Media mañana')),
                DropdownMenuItem(value: 'almuerzo', child: Text('Almuerzo')),
                DropdownMenuItem(value: 'media-tarde', child: Text('Media tarde')),
                DropdownMenuItem(value: 'cena', child: Text('Cena')),
              ],
              onChanged: (v) => mealType = v ?? 'almuerzo',
              decoration: const InputDecoration(labelText: 'Momento'),
            ),
            TextField(
              controller: foodCtrl,
              decoration: const InputDecoration(labelText: 'Alimento o preparación'),
            ),
            TextField(
              controller: volCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Volumen (ml)'),
            ),
            TextField(
              controller: protCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Proteína (g)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );

    if (confirmed == true && foodCtrl.text.trim().isNotEmpty) {
      await ApiClient().postDailyLogAction({
        'action': 'add-meal',
        'type': mealType,
        'food': foodCtrl.text.trim(),
        'volumeMl': int.tryParse(volCtrl.text) ?? 120,
        'proteinGrams': int.tryParse(protCtrl.text) ?? 0,
      });
      await onRefresh();
    }
  }

  Future<void> _showWaterSheet(BuildContext context, int waterActual, int waterTarget) async {
    final customCtrl = TextEditingController(text: '200');
    var currentWater = waterActual;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> addMl(int delta) async {
            if (saving) return;
            setSheetState(() => saving = true);
            try {
              final res = await ApiClient().postDailyLogAction({
                'action': 'add-water',
                'deltaMl': delta,
              });
              final updated = (res['todayLog'] as Map<String, dynamic>?)?['waterMl'] as num?;
              if (updated != null) {
                setSheetState(() => currentWater = updated.toInt());
              }
              await onRefresh();
            } finally {
              if (ctx.mounted) setSheetState(() => saving = false);
            }
          }

          Future<void> setWater(int exactMl) async {
            if (saving) return;
            setSheetState(() => saving = true);
            try {
              final res = await ApiClient().postDailyLogAction({
                'action': 'add-water',
                'waterMl': exactMl,
              });
              final updated = (res['todayLog'] as Map<String, dynamic>?)?['waterMl'] as num?;
              if (updated != null) {
                setSheetState(() => currentWater = updated.toInt());
              }
              await onRefresh();
            } finally {
              if (ctx.mounted) setSheetState(() => saving = false);
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Registrar hidratación',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6F9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text('Total consumido hoy',
                          style: TextStyle(fontSize: 12, color: Color(0xFF27677F))),
                      const SizedBox(height: 4),
                      Text(
                        '$currentWater / $waterTarget ml',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF173F39),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [100, 150, 250].map((ml) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: ml == 250 ? 0 : 8),
                        child: OutlinedButton(
                          onPressed: saving ? null : () => addMl(ml),
                          child: Text('+$ml ml'),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving || currentWater == 0 ? null : () => addMl(-150),
                        child: const Text('Restar 150 ml', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: saving || currentWater == 0 ? null : () => setWater(0),
                        icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFA84638)),
                        label: const Text(
                          'Reiniciar (0 ml)',
                          style: TextStyle(fontSize: 12, color: Color(0xFFA84638)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cantidad exacta (ml)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: saving
                          ? null
                          : () {
                              final ml = int.tryParse(customCtrl.text.trim());
                              if (ml != null && ml != 0) addMl(ml);
                            },
                      child: const Text('Sumar ml'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSupplementsSheet(BuildContext context, List<String> currentSupps) async {
    var selected = List<String>.from(currentSupps);
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> toggle(String value) async {
            if (saving) return;
            setSheetState(() => saving = true);
            try {
              final res = await ApiClient().postDailyLogAction({
                'action': 'toggle-supplement',
                'supplement': value,
              });
              final updated = ((res['todayLog'] as Map<String, dynamic>?)?['supplements'] as List?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  selected;
              setSheetState(() => selected = updated);
              await onRefresh();
            } finally {
              if (ctx.mounted) setSheetState(() => saving = false);
            }
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Suplementos de hoy',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ..._supplementOptions.map((opt) {
                  final val = opt['value']!;
                  final checked = selected.contains(val);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: saving ? null : (_) => toggle(val),
                    title: Text(opt['label']!, style: const TextStyle(fontSize: 13)),
                    controlAffinity: ListTileControlAffinity.trailing,
                  );
                }),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Listo'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSymptomsSheet(
    BuildContext context,
    Map<String, dynamic>? todayLog,
  ) async {
    final symptoms = (todayLog?['symptoms'] as Map<String, dynamic>?) ?? {};
    var nausea = symptoms['nausea'] == true;
    var vomiting = symptoms['vomiting'] == true;
    var diarrhea = symptoms['diarrhea'] == true;
    var tachycardia = symptoms['postprandialTachycardia'] == true;
    final hrCtrl = TextEditingController(
      text: symptoms['heartRate'] != null ? symptoms['heartRate'].toString() : '',
    );
    final weightCtrl = TextEditingController(
      text: todayLog?['weightKg'] != null ? todayLog!['weightKg'].toString() : '',
    );
    final notesCtrl = TextEditingController(text: symptoms['notes']?.toString() ?? '');
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Síntomas y peso de hoy',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: nausea,
                    onChanged: (v) => setSheetState(() => nausea = v ?? false),
                    title: const Text('Náuseas', style: TextStyle(fontSize: 13)),
                    dense: true,
                  ),
                  CheckboxListTile(
                    value: vomiting,
                    onChanged: (v) => setSheetState(() => vomiting = v ?? false),
                    title: const Text('Vómitos', style: TextStyle(fontSize: 13)),
                    dense: true,
                  ),
                  CheckboxListTile(
                    value: diarrhea,
                    onChanged: (v) => setSheetState(() => diarrhea = v ?? false),
                    title: const Text('Diarrea', style: TextStyle(fontSize: 13)),
                    dense: true,
                  ),
                  CheckboxListTile(
                    value: tachycardia,
                    onChanged: (v) => setSheetState(() => tachycardia = v ?? false),
                    title: const Text('Taquicardia postprandial', style: TextStyle(fontSize: 13)),
                    dense: true,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hrCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Frec. cardiaca (lpm)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Peso hoy (kg)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notas clínicas',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setSheetState(() => saving = true);
                            try {
                              await ApiClient().postDailyLogAction({
                                'action': 'save-symptoms',
                                'nausea': nausea,
                                'vomiting': vomiting,
                                'diarrhea': diarrhea,
                                'postprandialTachycardia': tachycardia,
                                if (hrCtrl.text.trim().isNotEmpty)
                                  'heartRate': int.tryParse(hrCtrl.text.trim()),
                                if (weightCtrl.text.trim().isNotEmpty)
                                  'weightKg': double.tryParse(weightCtrl.text.trim()),
                                'notes': notesCtrl.text.trim(),
                              });
                              await onRefresh();
                              if (ctx.mounted) Navigator.pop(ctx);
                            } finally {
                              if (ctx.mounted) setSheetState(() => saving = false);
                            }
                          },
                    child: Text(saving ? 'Guardando…' : 'Guardar síntomas y peso'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayLog = logsData['todayLog'] as Map<String, dynamic>?;
    final recentLogs = (logsData['recentLogs'] as List?) ?? [];
    final targets = (logsData['targets'] as Map<String, dynamic>?) ?? {};
    final proteinTarget = (targets['dailyProteinGrams'] as num?)?.toInt() ?? 60;
    final waterTarget = (targets['dailyWaterMl'] as num?)?.toInt() ?? 1800;
    final proteinActual = (todayLog?['proteinGrams'] as num?)?.toInt() ?? 0;
    final waterActual = (todayLog?['waterMl'] as num?)?.toInt() ?? 0;
    final supplements =
        (todayLog?['supplements'] as List?)?.map((e) => e.toString()).toList() ?? <String>[];
    final unlocked = session['assistantUnlocked'] == true;
    final alerts = (logsData['alerts'] as List?) ?? [];
    final user = (session['user'] as Map<String, dynamic>?) ?? {};
    final initialWeightKg = (user['initialWeightKg'] as num?)?.toDouble();
    final mascot = (logsData['mascot'] as Map<String, dynamic>?) ?? {};
    final exerciseStats = (logsData['exerciseStats'] as Map<String, dynamic>?) ?? {};
    final exerciseUnlocked = session['exerciseUnlocked'] == true;
    final exerciseCompleted = exerciseStats['completedToday'] == true;
    final bmi = (logsData['bmi'] as Map<String, dynamic>?) ?? {};

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (mascot.isNotEmpty) ...[
          MascotCard(
            mood: mascot['mood']?.toString() ?? 'encouraging',
            title: mascot['title']?.toString() ?? 'Ascle-Pet',
            message: mascot['message']?.toString() ?? '',
            proteinDone: proteinActual >= proteinTarget,
            waterDone: waterActual >= waterTarget,
            exerciseUnlocked: exerciseUnlocked,
            exerciseDone: exerciseCompleted,
          ),
          const SizedBox(height: 12),
        ],
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session['phaseTitle']?.toString() ?? 'Fase postoperatoria',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  session['phaseDescription']?.toString() ?? '',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                Text('Proteína: $proteinActual / $proteinTarget g',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: (proteinActual / proteinTarget).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 12),
                Text('Agua: $waterActual / $waterTarget ml',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: (waterActual / waterTarget).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFF27677F),
                ),
              ],
            ),
          ),
        ),
        if (alerts.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFFFF0ED),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Alertas clínicas activas',
                    style: TextStyle(color: Color(0xFFA84638), fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ...alerts.map((a) {
                    final map = a as Map<String, dynamic>;
                    return Text('• ${map['title']}: ${map['detail']}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF7C2D21)));
                  }),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('Registrar ahora', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.75,
          children: [
            _QuickActionCard(
              icon: Icons.restaurant,
              color: const Color(0xFF146C5A),
              bgColor: const Color(0xFFE7F5EE),
              title: 'Alimentos',
              subtitle: '${((todayLog?['meals'] as List?)?.length ?? 0)} hoy',
              onTap: () => _showAddMealDialog(context),
            ),
            _QuickActionCard(
              icon: Icons.water_drop_outlined,
              color: const Color(0xFF27677F),
              bgColor: const Color(0xFFE7F2F7),
              title: 'Agua',
              subtitle: '${(waterActual / 1000).toStringAsFixed(2)} L',
              onTap: () => _showWaterSheet(context, waterActual, waterTarget),
            ),
            _QuickActionCard(
              icon: Icons.medication_outlined,
              color: const Color(0xFFB15F22),
              bgColor: const Color(0xFFFFF1DF),
              title: 'Suplementos',
              subtitle: '${supplements.length} de 5',
              onTap: () => _showSupplementsSheet(context, supplements),
            ),
            _QuickActionCard(
              icon: Icons.monitor_heart_outlined,
              color: alerts.isNotEmpty ? const Color(0xFFA84638) : const Color(0xFF7453A6),
              bgColor: alerts.isNotEmpty ? const Color(0xFFFFF0ED) : const Color(0xFFF0EBF8),
              title: 'Síntomas y peso',
              subtitle: alerts.isNotEmpty
                  ? '${alerts.length} alerta(s)'
                  : todayLog?['weightKg'] != null
                      ? '${todayLog!['weightKg']} kg'
                      : 'Sin alertas',
              onTap: () => _showSymptomsSheet(context, todayLog),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _BmiTrendCard(bmi: bmi, onRefresh: onRefresh),
        const SizedBox(height: 16),
        _WeightTrendCard(
          initialWeightKg: initialWeightKg,
          recentLogs: recentLogs,
        ),
        const SizedBox(height: 16),
        Card(
          color: const Color(0xFF1D4C45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFD7F06C),
              child: Icon(Icons.smart_toy_outlined, color: Color(0xFF173F39)),
            ),
            title: const Text('Asistente Nutri',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            subtitle: Text(
              unlocked
                  ? 'Desbloqueado: consulta preparaciones limeñas y volúmenes.'
                  : 'Disponible al cumplir el mes 5 (${session['daysRemainingForAssistant']} días restantes).',
              style: const TextStyle(color: Color(0xFFC4D6D1), fontSize: 12),
            ),
            trailing: Icon(
              unlocked ? Icons.arrow_forward_ios : Icons.lock_outline,
              color: const Color(0xFFD7F06C),
              size: 18,
            ),
            onTap: onOpenAssistant,
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE4EAE7)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightTrendCard extends StatelessWidget {
  final double? initialWeightKg;
  final List<dynamic> recentLogs;

  const _WeightTrendCard({
    required this.initialWeightKg,
    required this.recentLogs,
  });

  @override
  Widget build(BuildContext context) {
    final points = <({String label, double weight})>[];
    final sorted = List<Map<String, dynamic>>.from(
      recentLogs.whereType<Map<String, dynamic>>(),
    )..sort((a, b) => (a['dateKey']?.toString() ?? '').compareTo(b['dateKey']?.toString() ?? ''));

    for (final item in sorted) {
      final w = (item['weightKg'] as num?)?.toDouble();
      final key = item['dateKey']?.toString() ?? '';
      if (w != null && key.length >= 10) {
        points.add((label: key.substring(5), weight: w));
      }
    }

    if (points.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: const Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            'Registra tu peso hoy en "Síntomas y peso" para ver tu curva de evolución.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ),
      );
    }

    final latestWeight = points.last.weight;
    final delta = initialWeightKg != null
        ? double.parse((latestWeight - initialWeightKg!).toStringAsFixed(1))
        : null;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'EVOLUCIÓN DE PESO',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black54),
                ),
                if (initialWeightKg != null)
                  Text(
                    'Inicial: ${initialWeightKg!.toStringAsFixed(1)} kg',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '$latestWeight kg',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                if (delta != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F5EE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${delta > 0 ? '+$delta' : delta} kg vs. inicial',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF146C5A),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 88,
              width: double.infinity,
              child: CustomPaint(
                painter: _WeightChartPainter(points.map((e) => e.weight).toList()),
              ),
            ),
            const SizedBox(height: 6),
            _ChartAxisLabels(
              labels: points.map((p) => '${p.label} (${p.weight})').toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  final List<double> weights;

  _WeightChartPainter(this.weights);

  @override
  void paint(Canvas canvas, Size size) {
    if (weights.isEmpty) return;

    final minW = weights.reduce(math.min) - 1;
    final maxW = weights.reduce(math.max) + 1;
    final span = math.max(1.0, maxW - minW);
    const padX = 10.0;
    const padY = 10.0;

    final offsets = <Offset>[];
    for (var i = 0; i < weights.length; i++) {
      final x = weights.length == 1
          ? size.width / 2
          : padX + (i / (weights.length - 1)) * (size.width - padX * 2);
      final y = padY + ((maxW - weights[i]) / span) * (size.height - padY * 2);
      offsets.add(Offset(x, y));
    }

    if (offsets.length > 1) {
      final linePaint = Paint()
        ..color = const Color(0xFF1B6759)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        path.lineTo(offsets[i].dx, offsets[i].dy);
      }
      canvas.drawPath(path, linePaint);
    }

    final fillPaint = Paint()..color = const Color(0xFFD7F06C);
    final strokePaint = Paint()
      ..color = const Color(0xFF173F39)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (final pt in offsets) {
      canvas.drawCircle(pt, 4.5, fillPaint);
      canvas.drawCircle(pt, 4.5, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) =>
      oldDelegate.weights != weights;
}

class _BmiTrendCard extends StatefulWidget {
  final Map<String, dynamic> bmi;
  final Future<void> Function() onRefresh;

  const _BmiTrendCard({required this.bmi, required this.onRefresh});

  @override
  State<_BmiTrendCard> createState() => _BmiTrendCardState();
}

class _BmiTrendCardState extends State<_BmiTrendCard> {
  final _heightCtrl = TextEditingController();
  bool _saving = false;

  Future<void> _saveHeight() async {
    final val = int.tryParse(_heightCtrl.text.trim());
    if (val == null || val < 100 || val > 250 || _saving) return;
    setState(() => _saving = true);
    try {
      await ApiClient().updateProfile({'heightCm': val});
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final heightCm = widget.bmi['heightCm'];
    if (heightCm == null) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ÍNDICE DE MASA CORPORAL (IMC)',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ingresa tu altura en cm para calcular tu IMC y ver su evolución histórica.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _heightCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Altura (cm) ej. 165',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _saveHeight,
                    child: Text(_saving ? '…' : 'Calcular'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final currentBmi = widget.bmi['currentBmi'];
    final initialBmi = widget.bmi['initialBmi'];
    final category = widget.bmi['category'] as Map<String, dynamic>?;
    final history = (widget.bmi['history'] as List?) ?? [];
    final bmiPoints = history.whereType<Map<String, dynamic>>().toList();
    final bmiValues = bmiPoints.map((e) => (e['bmi'] as num).toDouble()).toList();
    final bmiAxisLabels = bmiPoints.map((e) {
      final dateKey = (e['dateKey'] ?? '').toString();
      final shortDate = dateKey.length >= 5 ? dateKey.substring(5) : dateKey;
      return '$shortDate (${e['bmi']})';
    }).toList();
    final (badgeBg, badgeFg) = _bmiToneColors(category?['tone']?.toString());

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'ÍNDICE DE MASA CORPORAL (IMC)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Altura: $heightCm cm',
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${currentBmi ?? '—'}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                      if (category != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            category['label']?.toString() ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: badgeFg,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (initialBmi != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    'Inicial: $initialBmi',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ],
            ),
            if (bmiValues.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 84,
                width: double.infinity,
                child: CustomPaint(painter: _WeightChartPainter(bmiValues)),
              ),
              const SizedBox(height: 6),
              _ChartAxisLabels(labels: bmiAxisLabels),
            ],
          ],
        ),
      ),
    );
  }
}

(Color, Color) _bmiToneColors(String? tone) {
  switch (tone) {
    case 'ok':
      return (const Color(0xFFE7F5EE), const Color(0xFF146C5A));
    case 'warn':
      return (const Color(0xFFFFF3DF), const Color(0xFF9B531B));
    case 'alert':
      return (const Color(0xFFFFF0ED), const Color(0xFFA84638));
    default:
      return (const Color(0xFFE7F2F7), const Color(0xFF27677F));
  }
}

class _ChartAxisLabels extends StatelessWidget {
  final List<String> labels;

  const _ChartAxisLabels({required this.labels});

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();

    final List<String> visible;
    if (labels.length <= 4) {
      visible = labels;
    } else {
      final last = labels.length - 1;
      final indices = <int>{
        0,
        (last / 3).round(),
        ((2 * last) / 3).round(),
        last,
      }.toList()
        ..sort();
      visible = indices.map((i) => labels[i]).toList();
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (int i = 0; i < visible.length; i++)
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(
                left: i == 0 ? 0 : 4,
                right: i == visible.length - 1 ? 0 : 4,
              ),
              child: Text(
                visible[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: i == 0
                    ? TextAlign.left
                    : (i == visible.length - 1 ? TextAlign.right : TextAlign.center),
                style: const TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ),
          ),
      ],
    );
  }
}
