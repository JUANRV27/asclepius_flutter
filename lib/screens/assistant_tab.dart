import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../widgets/markdown_message.dart';

class AssistantTab extends StatefulWidget {
  final Map<String, dynamic> session;

  const AssistantTab({super.key, required this.session});

  @override
  State<AssistantTab> createState() => _AssistantTabState();
}

class _AssistantTabState extends State<AssistantTab> {
  static const _welcome = {
    'role': 'assistant',
    'text':
        'Hola. Puedo orientarte sobre preparaciones limeñas adaptadas y volúmenes seguros con respaldo ASMBS, IFSO, MINSA y CENAN.',
    'badge': 'RAG clínico activo',
  };

  final _api = ApiClient();
  final _controller = TextEditingController();
  final List<Map<String, String>> _messages = [Map<String, String>.from(_welcome)];
  bool _sending = false;
  bool _loadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final res = await _api.getAssistantHistory();
      final list = (res['messages'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _messages
            ..clear()
            ..add(Map<String, String>.from(_welcome));
          for (final item in list) {
            final map = item as Map<String, dynamic>;
            _messages.add({
              'role': map['role']?.toString() ?? 'assistant',
              'text': map['text']?.toString() ?? '',
              'badge': map['badge']?.toString() ?? '',
              'sources': (map['sources'] as List?)?.join(' · ') ?? '',
              'notice': map['notice']?.toString() ?? '',
            });
          }
          _loadingHistory = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _clearHistory() async {
    await _api.clearAssistantHistory();
    if (mounted) {
      setState(() {
        _messages
          ..clear()
          ..add(Map<String, String>.from(_welcome));
      });
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _sending = true;
    });

    try {
      final res = await _api.askAssistant(text);
      final sources = (res['sources'] as List?)?.join(' · ') ?? '';
      final badge = res['blocked'] == true
          ? 'Guardrail: bloqueo farmacológico'
          : res['urgent'] == true
              ? 'Guardrail: alerta clínica urgente'
              : res['warning'] == 'possible-overfill'
                  ? 'Guardrail: riesgo de sobrellenado'
                  : res['llmMode'] == 'groq'
                      ? 'Groq · ${res['model'] ?? 'Llama'}'
                      : 'RAG clínico local';
      setState(() {
        _messages.add({
          'role': 'assistant',
          'text': res['answer']?.toString() ?? '',
          'badge': badge,
          'sources': sources,
          'notice': res['providerNotice']?.toString() ?? '',
        });
      });
    } catch (e) {
      setState(() {
        _messages.add({'role': 'assistant', 'text': e.toString()});
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = widget.session['assistantUnlocked'] == true;
    if (!unlocked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 42, color: Color(0xFF9B531B)),
                  const SizedBox(height: 12),
                  const Text(
                    'Asistente bloqueado (< Mes 5)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Disponible en ${widget.session['daysRemainingForAssistant']} días. Durante los primeros 5 meses sigue la progresión prescrita por tu nutricionista.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Guías ASMBS · IFSO · MINSA · CENAN',
                style: TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600),
              ),
              if (_messages.length > 1)
                TextButton.icon(
                  onPressed: _clearHistory,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                  label: const Text('Limpiar chat', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        ),
        if (_loadingHistory)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (_, idx) {
              final msg = _messages[idx];
              final isUser = msg['role'] == 'user';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  constraints: const BoxConstraints(maxWidth: 340),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF173F39) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isUser && (msg['badge'] ?? '').isNotEmpty) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF4F1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            msg['badge']!,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF173F39),
                            ),
                          ),
                        ),
                      ],
                      if (isUser)
                        Text(
                          msg['text'] ?? '',
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                        )
                      else
                        MarkdownMessage(content: msg['text'] ?? ''),
                      if ((msg['notice'] ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          msg['notice']!,
                          style: const TextStyle(
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                      if ((msg['sources'] ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Fuentes: ${msg['sources']}',
                          style: const TextStyle(fontSize: 10, color: Colors.black54),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    hintText: 'Consulta una preparación limeña…',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
