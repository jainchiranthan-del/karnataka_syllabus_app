import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/chat_service.dart';
import '../services/openai_service.dart';
import '../services/custom_model_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _TypingDots extends StatelessWidget {
  final int phase;
  const _TypingDots({required this.phase});

  @override
  Widget build(BuildContext context) {
    const dotCount = 3;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(dotCount, (i) {
        final on = i <= phase;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4.0),
          width: on ? 8 : 6,
          height: on ? 8 : 6,
          decoration: BoxDecoration(
            color: on ? Theme.of(context).colorScheme.primary : Colors.grey,
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _service = ChatService();
  final OpenAiService _openAi = OpenAiService();
  final CustomModelService _custom = CustomModelService();
  String _provider = 'openai'; // 'openai' | 'custom' | 'local'
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;
  int _dotPhase = 0;
  Timer? _dotTimer;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final p = prefs.getString('chat_provider') ?? 'openai';
      setState(() => _provider = p);
    } catch (_) {}
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('chat_history') ?? '[]';
      final list = jsonDecode(raw) as List<dynamic>;
      setState(() {
        _messages.clear();
        for (final e in list) {
          _messages.add(Map<String, dynamic>.from(e as Map));
        }
      });
      await Future.delayed(const Duration(milliseconds: 100));
      _scrollToBottom();
    } catch (_) {
      // ignore
    }
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('chat_history', jsonEncode(_messages));
    } catch (_) {}
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final now = DateTime.now().toIso8601String();
    setState(() {
      _messages.add({'text': text, 'isUser': true, 'time': now});
      _controller.clear();
      _isSending = true;
    });
    _saveHistory();
    _scrollToBottom();

    // start typing animation
    _startDotTimer();
    String reply;
    try {
      if (_provider == 'custom') {
        try {
          reply = await _custom.sendMessage(text);
        } catch (e) {
          // fallback to local
          reply =
              'Custom provider error: ${e.toString()}\nFalling back to local responder.';
          final local = await _service.sendMessage(text);
          reply = '$reply\n\n$local';
        }
      } else if (_provider == 'local') {
        reply = await _service.sendMessage(text);
      } else {
        // default: openai then custom then local
        try {
          final key = await _openAi.getApiKey();
          if (key != null && key.trim().isNotEmpty) {
            reply = await _openAi.sendMessage(text);
          } else {
            throw StateError('OpenAI key not set');
          }
        } catch (e) {
          // try custom
          try {
            reply = await _custom.sendMessage(text);
          } catch (_) {
            // final fallback local
            reply = await _service.sendMessage(text);
          }
        }
      }
    } catch (e) {
      reply = 'Error while getting reply: ${e.toString()}';
    }
    _stopDotTimer();
    final replyTime = DateTime.now().toIso8601String();
    setState(() {
      _messages.add({'text': reply, 'isUser': false, 'time': replyTime});
      _isSending = false;
    });
    await _saveHistory();
    _scrollToBottom();
  }

  void _startDotTimer() {
    _dotTimer?.cancel();
    _dotPhase = 0;
    _dotTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      setState(() => _dotPhase = (_dotPhase + 1) % 3);
    });
  }

  void _stopDotTimer() {
    _dotTimer?.cancel();
    _dotTimer = null;
    setState(() => _dotPhase = 0);
  }

  Future<void> _configureCustom(BuildContext context) async {
    final currentEndpoint = await _custom.getEndpoint() ?? '';
    final currentToken = await _custom.getToken() ?? '';
    final endpointController = TextEditingController(text: currentEndpoint);
    final tokenController = TextEditingController(text: currentToken);
    final res = await showDialog<bool?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configure Custom Endpoint'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: endpointController,
              decoration: const InputDecoration(labelText: 'Endpoint URL'),
            ),
            TextField(
              controller: tokenController,
              decoration: const InputDecoration(
                labelText: 'Auth token (optional)',
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final e = endpointController.text.trim();
              final t = tokenController.text.trim();
              if (e.isEmpty) {
                await _custom.clear();
              } else {
                await _custom.setEndpoint(e);
                await _custom.setToken(t);
              }
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (res == true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Custom endpoint saved')));
    }
  }

  Widget _buildBubble(Map<String, dynamic> m) {
    final isUser = (m['isUser'] ?? false) as bool;
    final text = (m['text'] ?? '') as String;
    final time = m['time'] as String? ?? '';
    final displayTime = time.isNotEmpty
        ? DateTime.tryParse(time)?.toLocal().toString().split('.').first
        : '';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 350),
      builder: (context, val, child) {
        final offset = 30 * (1 - val);
        return Opacity(
          opacity: val,
          child: Transform.translate(
            offset: Offset(isUser ? offset : -offset, 0),
            child: child,
          ),
        );
      },
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isUser
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    color: isUser
                        ? Colors.white
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
                if (displayTime != null && displayTime.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6.0),
                    child: Text(
                      displayTime,
                      style: TextStyle(
                        fontSize: 11,
                        color: isUser ? Colors.white70 : Colors.black45,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'configure_custom') {
                await _configureCustom(context);
                return;
              }
              setState(() => _provider = v);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('chat_provider', v);
            },
            itemBuilder: (ctx) => [
              CheckedPopupMenuItem(
                value: 'openai',
                checked: _provider == 'openai',
                child: const Text('Use OpenAI'),
              ),
              CheckedPopupMenuItem(
                value: 'custom',
                checked: _provider == 'custom',
                child: const Text('Use Custom'),
              ),
              CheckedPopupMenuItem(
                value: 'local',
                checked: _provider == 'local',
                child: const Text('Use Local'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'configure_custom',
                child: Text('Configure Custom Endpoint'),
              ),
            ],
            icon: const Icon(Icons.settings),
          ),
          IconButton(
            tooltip: 'OpenAI API Key',
            icon: const Icon(Icons.vpn_key),
            onPressed: () async {
              final current = await _openAi.getApiKey() ?? '';
              final controller = TextEditingController(text: current);
              final res = await showDialog<bool?>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('OpenAI API Key'),
                  content: TextField(
                    controller: controller,
                    decoration: const InputDecoration(hintText: 'sk-...'),
                    obscureText: true,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop(false);
                      },
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final v = controller.text.trim();
                        if (v.isEmpty) {
                          await _openAi.clearApiKey();
                        } else {
                          await _openAi.setApiKey(v);
                        }
                        Navigator.of(ctx).pop(true);
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
              if (res == true) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('OpenAI key saved')),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scroll_controller_fix(),
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length + (_isSending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index < _messages.length) {
                    final m = _messages[index];
                    return _buildBubble(m);
                  }
                  // typing indicator bubble
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.6,
                      ),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircleAvatar(
                              radius: 12,
                              child: Icon(Icons.chat_bubble, size: 16),
                            ),
                            const SizedBox(width: 8),
                            _TypingDots(phase: _dotPhase),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask anything about the syllabus...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isSending ? null : _send,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper to avoid analyzer complaining about direct controller reference
  ScrollController _scroll_controller_fix() => _scrollController;
}
