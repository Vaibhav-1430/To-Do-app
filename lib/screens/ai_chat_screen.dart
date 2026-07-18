import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ai/models/chat_message.dart';
import '../providers/ai_chat_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// The AI assistant — a ChatGPT-style surface, but always grounded in the
/// user's real tasks (never a generic chatbot). Styled with the existing
/// HoneyDo design system; adds a screen without altering any existing one.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(AiChatProvider chat, String text) {
    if (text.trim().isEmpty) return;
    _controller.clear();
    chat.send(text);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent + 120,
      duration: AppMotion.base,
      curve: AppMotion.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<AiChatProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _appBar(chat),
      body: Column(
        children: [
          Expanded(
            child: chat.messages.isEmpty
                ? _empty(chat)
                : ListView.builder(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.lg),
                    itemCount: chat.messages.length,
                    itemBuilder: (context, i) =>
                        _bubble(chat.messages[i]),
                  ),
          ),
          _composer(chat),
        ],
      ),
    );
  }

  PreferredSizeWidget _appBar(AiChatProvider chat) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: AppGradients.honey,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: AppColors.textOnHoney, size: 17),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('AI Assistant',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              Text(
                chat.isLive ? 'Powered by ${chat.providerName}' : 'Offline mode',
                style: TextStyle(
                  color: chat.isLive
                      ? AppColors.honey
                      : AppColors.textTertiary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        if (chat.messages.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded,
                color: AppColors.textTertiary, size: 20),
            onPressed: chat.clearConversation,
          ),
      ],
    );
  }

  Widget _empty(AiChatProvider chat) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                gradient: AppGradients.honeyGlow,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppShadows.glow(AppColors.honey, opacity: 0.4),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.textOnHoney, size: 34),
            ),
            const SizedBox(height: AppSpacing.xl),
            const Text('How can I help you today?',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4)),
            const SizedBox(height: 6),
            const Text(
              'I know your tasks, schedule and streak.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.center,
              children: AiChatProvider.suggestions
                  .map((s) => _suggestionChip(chat, s))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _suggestionChip(AiChatProvider chat, String text) {
    return GestureDetector(
      onTap: () => _send(chat, text),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bolt_rounded, size: 14, color: AppColors.honey),
            const SizedBox(width: 6),
            Text(text,
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final isUser = m.isUser;
    return FadeSlideIn(
      offset: 12,
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.82),
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: 12),
          decoration: BoxDecoration(
            gradient: isUser ? AppGradients.honey : null,
            color: isUser ? null : AppColors.surfaceElevated,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.lg),
              topRight: const Radius.circular(AppRadius.lg),
              bottomLeft: Radius.circular(isUser ? AppRadius.lg : 4),
              bottomRight: Radius.circular(isUser ? 4 : AppRadius.lg),
            ),
            border:
                isUser ? null : Border.all(color: AppColors.border),
          ),
          child: m.status == ChatMessageStatus.sending
              ? const _TypingDots()
              : Text(
                  m.text,
                  style: TextStyle(
                    color: isUser
                        ? AppColors.textOnHoney
                        : (m.status == ChatMessageStatus.failed
                            ? AppColors.danger
                            : AppColors.textPrimary),
                    fontSize: 14.5,
                    height: 1.5,
                    fontWeight:
                        isUser ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _composer(AiChatProvider chat) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontSize: 14.5),
              cursorColor: AppColors.honey,
              decoration: InputDecoration(
                hintText: 'Ask anything about your day…',
                hintStyle: const TextStyle(color: AppColors.textTertiary),
                filled: true,
                fillColor: AppColors.surfaceElevated,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide:
                      const BorderSide(color: AppColors.honey, width: 1.4),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          GestureDetector(
            onTap: chat.sending ? null : () => _send(chat, _controller.text),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: chat.sending ? null : AppGradients.honey,
                color: chat.sending ? AppColors.surfaceHigh : null,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: chat.sending
                  ? const Padding(
                      padding: EdgeInsets.all(13),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation(AppColors.textTertiary),
                      ),
                    )
                  : const Icon(Icons.arrow_upward_rounded,
                      color: AppColors.textOnHoney, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated three-dot "typing" indicator for a pending assistant reply.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = (_c.value + i * 0.2) % 1.0;
            final opacity = 0.3 + 0.7 * (1 - (t - 0.5).abs() * 2).clamp(0, 1);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Opacity(
                opacity: opacity.toDouble(),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.honey,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
