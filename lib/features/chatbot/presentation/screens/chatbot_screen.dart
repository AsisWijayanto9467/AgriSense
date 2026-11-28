import 'package:flutter/material.dart';
import 'package:firebase_ai/firebase_ai.dart';
import '../../../../core/constants/app_colors.dart';

enum _AiStatus { checking, connected, failed }

class _Msg {
  final String text;
  final bool isUser;
  final bool isError;
  const _Msg(this.text, {required this.isUser, this.isError = false});
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  static const _modelName = 'gemini-2.5-flash';

  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_Msg> _messages = [];

  late final GenerativeModel _model;
  late ChatSession _chat;

  _AiStatus _status = _AiStatus.checking;
  String _statusDetail = '';
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _model = FirebaseAI.googleAI().generativeModel(
      model: _modelName,
      systemInstruction: Content.system(
        'Kamu adalah asisten pertanian AgriSense. '
        'Jawab singkat, jelas, dan dalam Bahasa Indonesia.',
      ),
    );
    _chat = _model.startChat();
    _checkConnection();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ===== TES KONEKSI KE AI =====
  Future<void> _checkConnection() async {
    setState(() {
      _status = _AiStatus.checking;
      _statusDetail = '';
    });
    try {
      final res = await _model.generateContent(
        [Content.text('Balas dengan satu kata saja: halo')],
      );
      debugPrint('✅ Gemini OK: ${res.text}');
      if (!mounted) return;
      setState(() {
        _status = _AiStatus.connected;
        _statusDetail = 'Respons tes: ${(res.text ?? '-').trim()}';
      });
    } catch (e) {
      debugPrint('❌ Gemini gagal: $e');
      if (!mounted) return;
      setState(() {
        _status = _AiStatus.failed;
        _statusDetail = e.toString();
      });
    }
  }

  // ===== KIRIM PESAN =====
  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _isSending) return;

    _inputCtrl.clear();
    setState(() {
      _messages.add(_Msg(text, isUser: true));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final res = await _chat.sendMessage(Content.text(text));
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg(res.text ?? '(Tidak ada respons)', isUser: false));
        _status = _AiStatus.connected;
      });
    } catch (e) {
      debugPrint('❌ Chat gagal: $e');
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg('Gagal: $e', isUser: false, isError: true));
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    }
  }

  void _resetChat() {
    setState(() {
      _messages.clear();
      _chat = _model.startChat();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _buildHeader(),
          _buildStatusBanner(),
          Expanded(child: _buildMessages()),
          _buildInputBar(),
        ],
      ),
    );
  }

  // ===== HEADER =====
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Row(
        children: [
          const Icon(Icons.smart_toy, size: 28, color: AppColors.primary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'AI Chatbot',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Percakapan baru',
            icon: const Icon(Icons.refresh, color: AppColors.onSurfaceVariant),
            onPressed: _messages.isEmpty ? null : _resetChat,
          ),
        ],
      ),
    );
  }

  // ===== INDIKATOR STATUS KONEKSI =====
  Widget _buildStatusBanner() {
    late final Color color;
    late final IconData icon;
    late final String title;

    switch (_status) {
      case _AiStatus.checking:
        color = AppColors.onSurfaceVariant;
        icon = Icons.sync;
        title = 'Menghubungkan ke AI...';
        break;
      case _AiStatus.connected:
        color = AppColors.primary;
        icon = Icons.check_circle;
        title = 'AI terhubung ($_modelName)';
        break;
      case _AiStatus.failed:
        color = AppColors.error;
        icon = Icons.error;
        title = 'AI gagal terhubung';
        break;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _status == _AiStatus.checking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (_statusDetail.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      _statusDetail,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_status != _AiStatus.checking)
            InkWell(
              onTap: _checkConnection,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.refresh, size: 18, color: color),
              ),
            ),
        ],
      ),
    );
  }

  // ===== DAFTAR PESAN =====
  Widget _buildMessages() {
    if (_messages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Tanyakan apa saja seputar pertanian,\nmisalnya: "Kenapa daun cabai saya menguning?"',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _messages.length + (_isSending ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == _messages.length) return const _TypingBubble();
        return _Bubble(msg: _messages[i]);
      },
    );
  }

  // ===== INPUT =====
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputCtrl,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Tulis pertanyaan...',
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                ),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: _isSending ? null : _send,
            icon: const Icon(Icons.send_rounded),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

// ===== BUBBLE CHAT =====
class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final isUser = msg.isUser;
    final bg = msg.isError
        ? AppColors.error.withOpacity(0.1)
        : isUser
            ? AppColors.primary
            : AppColors.surface;
    final fg = msg.isError
        ? AppColors.error
        : isUser
            ? Colors.white
            : AppColors.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: isUser ? null : Border.all(color: AppColors.outlineVariant),
        ),
        child: SelectableText(
          msg.text,
          style: TextStyle(fontSize: 14, height: 1.4, color: fg),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}