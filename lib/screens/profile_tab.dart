import 'package:flutter/material.dart';
import '../services/api_client.dart';

class ProfileTab extends StatefulWidget {
  final Map<String, dynamic> session;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLogout;

  const ProfileTab({
    super.key,
    required this.session,
    required this.onRefresh,
    required this.onLogout,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _heightCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = (widget.session['user'] as Map<String, dynamic>?) ?? {};
    _nameCtrl = TextEditingController(text: user['fullName']?.toString() ?? '');
    _weightCtrl = TextEditingController(
      text: user['initialWeightKg'] != null ? user['initialWeightKg'].toString() : '',
    );
    _heightCtrl = TextEditingController(
      text: user['heightCm'] != null ? user['heightCm'].toString() : '',
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient().updateProfile({
        'fullName': _nameCtrl.text.trim(),
        if (_weightCtrl.text.trim().isNotEmpty)
          'initialWeightKg': double.tryParse(_weightCtrl.text.trim()),
        if (_heightCtrl.text.trim().isNotEmpty)
          'heightCm': int.tryParse(_heightCtrl.text.trim()),
      });
      await widget.onRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ficha clínica actualizada')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = (widget.session['user'] as Map<String, dynamic>?) ?? {};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user['email']?.toString() ?? '',
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
                if (widget.session['assignedProfessionalName'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Profesional asignado: ${widget.session['assignedProfessionalName']}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1C685A),
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Peso inicial (kg)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _heightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Altura (cm)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Guardando…' : 'Guardar ficha'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: widget.onLogout,
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
