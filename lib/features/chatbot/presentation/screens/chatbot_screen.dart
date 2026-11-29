import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/chatbot_api.dart';
import '../../domain/chat_message.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final _api = ChatbotApi();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  final List<String> _suggestions = [
    'How do I care for my chili plants?',
    'Why are my plant leaves turning yellow?',
    'When should I fertilize my plants?',
    'How often should I check soil moisture?',
  ];

  @override
  void initState() {
    super.initState();
    _messages.add(ChatMessage(
      text: 'Hi there! I\'m **AgriSense AI**. I\'m ready to help with your garden. '
          'Ask me about **watering**, **fertilizing**, **pest control**, '
          'or anything about plant care! 🌱',
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendMessage({String? suggestedText}) async {
    if (_isLoading) return;

    final text = (suggestedText ?? _msgCtrl.text).trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
      _msgCtrl.clear();
    });
    _scrollToBottom();

    await _fetchReply(text);
  }

  Future<void> _fetchReply(String text) async {
    try {
      final reply = await _api.sendMessage(text: text);
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(
          text: reply,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('🔴 Chatbot Error: $e');
      String userMessage;
      if (e.toString().contains('429')) {
        userMessage =
            '⚠️ Terlalu banyak permintaan. Mohon tunggu **1-2 menit** lalu coba lagi.';
      } else if (e.toString().contains('401') ||
          e.toString().contains('403')) {
        userMessage = '⚠️ **API Key Groq bermasalah**. Periksa kembali key Anda.';
      } else if (e.toString().contains('503')) {
        userMessage = '⚠️ Server AI sedang sibuk. Mohon tunggu sebentar.';
      } else {
        userMessage = '⚠️ Terjadi kesalahan koneksi. Coba lagi nanti.';
      }

      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(
          text: userMessage,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 1,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AgriSense AI',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onSurface)),
                Text('Your Smart Plant Care Assistant',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.secondary)),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: AppColors.healthyContainer,
                borderRadius: BorderRadius.circular(999)),
            child: const Row(
              children: [
                Icon(Icons.circle, size: 8, color: AppColors.healthy),
                SizedBox(width: 4),
                Text('Online',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onHealthyContainer)),
              ],
            ),
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(16),
                itemCount:
                    _messages.length + (_messages.length == 1 ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == 1 && _messages.length == 1) {
                    return _buildSuggestedQuestions();
                  }
                  final msg = _messages[index];
                  return _buildMessageBubble(msg);
                },
              ),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary)),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border:
                    Border(top: BorderSide(color: AppColors.outlineVariant)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Ask AgriSense AI...',
                        hintStyle: const TextStyle(
                            fontSize: 14,
                            color: AppColors.onSurfaceVariant),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                                color: AppColors.outline)),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                                color: AppColors.outline)),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                                color: AppColors.primary, width: 1.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _isLoading ? null : () => _sendMessage(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _isLoading
                            ? AppColors.surfaceContainer
                            : AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.send,
                          color: _isLoading
                              ? AppColors.onSurfaceVariant
                              : Colors.white,
                          size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.isUser;
    final timeStr = DateFormat('HH:mm a').format(msg.timestamp);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser)
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 8, top: 4),
              decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle),
              child: const Icon(Icons.eco,
                  size: 18, color: AppColors.primary),
            ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isUser ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isUser ? 16 : 4),
                  topRight: Radius.circular(isUser ? 4 : 16),
                  bottomLeft: const Radius.circular(16),
                  bottomRight: const Radius.circular(16),
                ),
                border: isUser
                    ? null
                    : Border.all(color: AppColors.outlineVariant),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.text.isNotEmpty)
                    // Render markdown untuk pesan AI
                    isUser
                        ? Text(
                            msg.text,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              height: 1.4,
                            ),
                          )
                        : MarkdownBody(
                            data: msg.text,
                            selectable: true,
                            styleSheet: _buildMarkdownStyle(),
                          ),
                  const SizedBox(height: 4),
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 10,
                      color: isUser
                          ? AppColors.primaryContainer
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Style khusus untuk markdown
  MarkdownStyleSheet _buildMarkdownStyle() {
    return MarkdownStyleSheet(
      p: const TextStyle(
        fontSize: 14,
        color: AppColors.onSurface,
        height: 1.5,
      ),
      strong: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: AppColors.onSurface,
      ),
      em: const TextStyle(
        fontSize: 14,
        fontStyle: FontStyle.italic,
        color: AppColors.onSurface,
      ),
      h1: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
        height: 1.4,
      ),
      h2: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
        height: 1.4,
      ),
      h3: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.onSurface,
        height: 1.4,
      ),
      listBullet: const TextStyle(
        fontSize: 14,
        color: AppColors.primary,
        fontWeight: FontWeight.bold,
      ),
      listBulletPadding: const EdgeInsets.only(right: 8),
      code: const TextStyle(
        fontSize: 12,
        backgroundColor: AppColors.surfaceContainer,
        color: AppColors.primary,
        fontFamily: 'monospace',
      ),
      codeblockDecoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      codeblockPadding: const EdgeInsets.all(8),
      blockSpacing: 8,
      tableHead: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: AppColors.onSurface,
      ),
      tableBody: const TextStyle(
        fontSize: 12,
        color: AppColors.onSurface,
      ),
      tableBorder: TableBorder.all(
        color: AppColors.outlineVariant,
        width: 1,
      ),
      tableCellsPadding: const EdgeInsets.all(8),
      blockquote: const TextStyle(
        fontSize: 13,
        fontStyle: FontStyle.italic,
        color: AppColors.onSurfaceVariant,
      ),
      blockquoteDecoration: const BoxDecoration(
        color: AppColors.surfaceContainer,
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 3),
        ),
      ),
      blockquotePadding: const EdgeInsets.all(8),
      a: const TextStyle(
        fontSize: 14,
        color: AppColors.primary,
        decoration: TextDecoration.underline,
      ),
    );
  }

  Widget _buildSuggestedQuestions() {
    return Padding(
      padding: const EdgeInsets.only(left: 40, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Suggested questions',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 8),
          ..._suggestions.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: _isLoading
                      ? null
                      : () => _sendMessage(suggestedText: s),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text(s,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary))),
                        const Icon(Icons.arrow_forward,
                            size: 16, color: AppColors.secondary),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}