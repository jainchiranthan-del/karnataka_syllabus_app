import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _service = ChatService();
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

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

    final reply = await _service.sendMessage(text);
    final replyTime = DateTime.now().toIso8601String();
    setState(() {
      _messages.add({'text': reply, 'isUser': false, 'time': replyTime});
      _isSending = false;
    });
    await _saveHistory();
    _scrollToBottom();
  }

  Widget _buildBubble(Map<String, dynamic> m) {
    final isUser = (m['isUser'] ?? false) as bool;
    final text = (m['text'] ?? '') as String;
    final time = m['time'] as String? ?? '';
    final displayTime = time.isNotEmpty
        ? DateTime.tryParse(time)?.toLocal().toString().split('.').first
        : '';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isUser ? Colors.blue.shade400 : Colors.grey.shade100,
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
                style: TextStyle(color: isUser ? Colors.white : Colors.black87),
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
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final m = _messages[index];
                  return _buildBubble(m);
                },
              ),
            ),
            if (_isSending) const LinearProgressIndicator(),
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
