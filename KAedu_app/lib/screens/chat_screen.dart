import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/chat_service.dart';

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
    final dotCount = 3;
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
    final reply = await _service.sendMessage(text);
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

  Widget _buildBubble(Map<String, dynamic> m) {
    final isUser = (m['isUser'] ?? false) as bool;
    final text = (m['text'] ?? '') as String;
    final time = m['time'] as String? ?? '';
    final displayTime = time.isNotEmpty
        ? DateTime.tryParse(time)?.toLocal().toString().split('.').first
        : '';
    // simple fade+slide animation for message appearance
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
      appBar: AppBar(title: const Text('Chat')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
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
}
