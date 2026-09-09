import 'package:flutter/material.dart';

import '../core/api_key_store.dart';
import '../services/gemini_service.dart';
import '../theme/app_theme.dart';
import '../utils/report_text_format.dart';

/// Toprak odaklı asistan sohbeti.
class SoilChatSheet extends StatefulWidget {
  const SoilChatSheet({super.key, this.initialSoilContext});

  /// Tahmin sekmesinden gelen son yerel tahmin (Türkçe gösterim metni).
  final String? initialSoilContext;

  static Future<void> show(BuildContext context, {String? soilContext}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SoilChatSheet(initialSoilContext: soilContext),
    );
  }

  @override
  State<SoilChatSheet> createState() => _SoilChatSheetState();
}

class _SoilChatSheetState extends State<SoilChatSheet> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_ChatMsg>[];

  GeminiService? _service;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final key = await ApiKeyStore.resolve();
    if (!mounted) return;
    if (key.isEmpty) {
      setState(() {
        _error =
            'Bulut asistan anahtarı tanımlı değil. lib/core/api_key_store.dart içinde anahtarı güncelleyin (veya --dart-define=OPENROUTER_KEY).';
      });
      return;
    }
    _service = GeminiService(apiKey: key);
    if (widget.initialSoilContext != null &&
        widget.initialSoilContext!.isNotEmpty) {
      _messages.add(
        _ChatMsg(
          role: _MsgRole.model,
          text:
              'Merhaba. Son yerel tahmin: ${widget.initialSoilContext}. Toprak, sulama, gübre veya ekim hakkında sorularınızı yazabilirsiniz.',
        ),
      );
    } else {
      _messages.add(
        const _ChatMsg(
          role: _MsgRole.model,
          text:
              'Merhaba, toprak ve tarım konularında size yardımcı olabilirim. Sorunuzu yazın.',
        ),
      );
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    final service = _service;
    if (service == null) return;

    final history = _messages
        .map((m) => ChatTurn(
              role: m.role == _MsgRole.user ? 'user' : 'assistant',
              text: m.text,
            ))
        .toList();

    setState(() {
      _messages.add(_ChatMsg(role: _MsgRole.user, text: text));
      _controller.clear();
      _busy = true;
      _error = null;
    });
    _scrollToEnd();

    try {
      final reply = await service.sendChatMessage(
        history: history,
        message: text,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMsg(role: _MsgRole.model, text: reply));
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _messages.add(
          _ChatMsg(
            role: _MsgRole.model,
            text: 'Hata: $e',
          ),
        );
      });
    }
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: pad),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.eco, color: AppColors.forest),
                  const SizedBox(width: 8),
                  Text(
                    'Toprak Asistanı',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: _messages.length + (_busy ? 1 : 0),
                itemBuilder: (context, i) {
                  if (_busy && i == _messages.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  final m = _messages[i];
                  final isUser = m.role == _MsgRole.user;
                  return Align(
                    alignment:
                        isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.82,
                      ),
                      decoration: BoxDecoration(
                        color: isUser
                            ? AppColors.leaf.withValues(alpha: 0.2)
                            : AppColors.paper,
                        borderRadius: BorderRadius.circular(14).copyWith(
                          bottomRight: isUser
                              ? const Radius.circular(4)
                              : const Radius.circular(14),
                          bottomLeft: !isUser
                              ? const Radius.circular(4)
                              : const Radius.circular(14),
                        ),
                        border: Border.all(
                          color: isUser
                              ? AppColors.leaf.withValues(alpha: 0.35)
                              : AppColors.sand,
                        ),
                      ),
                      child: isUser
                          ? Text(
                              m.text,
                              style: Theme.of(context).textTheme.bodyMedium,
                            )
                          : Text.rich(
                              TextSpan(
                                style: Theme.of(context).textTheme.bodyMedium,
                                children: ReportTextFormat.buildSpans(
                                  m.text,
                                  Theme.of(context).textTheme.bodyMedium!,
                                ),
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Toprak ile ilgili sorunuzu yazın…',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _busy ? null : _send,
                      child: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _MsgRole { user, model }

class _ChatMsg {
  const _ChatMsg({required this.role, required this.text});
  final _MsgRole role;
  final String text;
}
