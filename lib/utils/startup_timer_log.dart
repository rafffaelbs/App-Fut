import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// TEMPORÁRIO (FP5): guarda os logs `[startup]` em memória para copiar no app.
class StartupTimerLog {
  StartupTimerLog._();

  static final List<String> _lines = [];
  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  static void record(String message) {
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}.'
        '${now.millisecond.toString().padLeft(3, '0')}';
    final line = '$ts $message';
    _lines.add(line);
    version.value++;
    debugPrint(line);
  }

  static String dump() => _lines.join('\n');

  static void clear() {
    _lines.clear();
    version.value++;
  }
}

/// Botão discreto flutuante para abrir e copiar os logs `[startup]`.
class StartupLogOverlay extends StatefulWidget {
  final Widget child;

  const StartupLogOverlay({super.key, required this.child});

  @override
  State<StartupLogOverlay> createState() => _StartupLogOverlayState();
}

class _StartupLogOverlayState extends State<StartupLogOverlay> {
  bool _open = false;
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: StartupTimerLog.dump()));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_open)
          Positioned.fill(
            child: Material(
              color: Colors.black87,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Logs [startup]',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF121826),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: ValueListenableBuilder<int>(
                            valueListenable: StartupTimerLog.version,
                            builder: (_, _, _) => SingleChildScrollView(
                              child: SelectableText(
                                StartupTimerLog.dump().isEmpty
                                    ? '(sem logs ainda)'
                                    : StartupTimerLog.dump(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: StartupTimerLog.clear,
                            child: const Text('Limpar'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _copy,
                            child: Text(_copied ? 'Copiado!' : 'Copiar'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => setState(() => _open = false),
                            child: const Text('Fechar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (!_open)
          Positioned(
            right: 12,
            bottom: 12,
            child: SafeArea(
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _open = true),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      'Logs',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
