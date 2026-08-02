import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../models/career_recommendation.dart';
import '../models/chat_message.dart';
import '../models/consultation_stage.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../ui/app_theme.dart';
import '../widgets/brand_mark.dart';
import 'auth_dialog.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _inputFocus = FocusNode();
  int _lastVisualItemCount = -1;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _send() {
    final chat = context.read<ChatProvider>();
    final value = _messageController.text.trim();
    if (value.isEmpty || chat.isSending || chat.isLoadingHistory) return;
    _messageController.clear();
    chat.sendMessage(value);
    _inputFocus.requestFocus();
  }

  void _sendSuggestion(String value) {
    _messageController.text = value;
    _send();
  }

  void _scheduleScroll(ChatProvider chat) {
    final visualCount = chat.messages.length + (chat.isSending ? 1 : 0);
    if (visualCount == _lastVisualItemCount) return;
    _lastVisualItemCount = visualCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _showHistory() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (_) =>
          const SafeArea(child: SizedBox(height: 520, child: _HistoryPanel())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final auth = context.watch<AuthProvider>();
    _scheduleScroll(chat);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          tooltip: 'Về trang chào',
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: BrandMark(
          size: 38,
          showName: MediaQuery.sizeOf(context).width >= 520,
        ),
        actions: [
          if (auth.isSignedIn)
            IconButton(
              tooltip: 'Lịch sử trò chuyện',
              onPressed: _showHistory,
              icon: const Icon(Icons.history_rounded),
            ),
          if (auth.isSignedIn)
            PopupMenuButton<String>(
              tooltip: 'Tài khoản',
              onSelected: (value) {
                if (value == 'logout') auth.signOut();
              },
              itemBuilder: (_) => [
                PopupMenuItem(enabled: false, child: Text(auth.displayName)),
                const PopupMenuItem(
                  value: 'logout',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.logout_rounded),
                    title: Text('Đăng xuất'),
                  ),
                ),
              ],
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: auth.isConfigured
                    ? () => showAuthDialog(context)
                    : null,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Đăng nhập'),
              ),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final showSidebar = constraints.maxWidth >= 980 && auth.isSignedIn;
          return Row(
            children: [
              if (showSidebar)
                const SizedBox(width: 300, child: _HistoryPanel()),
              if (showSidebar) const VerticalDivider(width: 1),
              Expanded(
                child: Column(
                  children: [
                    if (!auth.isSignedIn)
                      _GuestBanner(
                        canSignIn: auth.isConfigured,
                        onSignIn: () => showAuthDialog(context),
                      ),
                    if (!chat.isGeminiConfigured)
                      const _ConfigBanner(
                        message:
                            'Chưa có GEMINI_API_KEY. Giao diện hoạt động nhưng chưa thể nhận phản hồi AI.',
                      ),
                    if (chat.errorMessage != null)
                      _ErrorBanner(
                        message: chat.errorMessage!,
                        canRetry:
                            chat.messages.isNotEmpty &&
                            chat.messages.last.isUser &&
                            !chat.isSending,
                        onRetry: chat.retryLastMessage,
                        onDismiss: chat.clearError,
                      ),
                    if (chat.currentStage != null)
                      _ConsultationProgress(stage: chat.currentStage!),
                    Expanded(
                      child: chat.isLoadingHistory
                          ? const Center(child: CircularProgressIndicator())
                          : _MessageList(
                              controller: _scrollController,
                              messages: chat.messages,
                              isSending: chat.isSending,
                              onSuggestion: _sendSuggestion,
                              onFollowUp: _sendSuggestion,
                            ),
                    ),
                    _Composer(
                      controller: _messageController,
                      focusNode: _inputFocus,
                      enabled: !chat.isSending && !chat.isLoadingHistory,
                      onSend: _send,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.controller,
    required this.messages,
    required this.isSending,
    required this.onSuggestion,
    required this.onFollowUp,
  });

  final ScrollController controller;
  final List<ChatMessage> messages;
  final bool isSending;
  final ValueChanged<String> onSuggestion;
  final ValueChanged<String> onFollowUp;

  static const suggestions = [
    'Mình thích Toán và Tin học, nên tìm hiểu ngành nào?',
    'Hãy giúp mình khám phá điểm mạnh nghề nghiệp.',
    'Mình chưa biết mình thích gì, nên bắt đầu từ đâu?',
  ];

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return SingleChildScrollView(
        controller: controller,
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              children: [
                const SizedBox(height: 28),
                const BrandMark(showName: false, size: 76),
                const SizedBox(height: 22),
                Text(
                  'Chào bạn! Mình có thể giúp bạn\nkhám phá hướng đi phù hợp.',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Hãy bắt đầu bằng một câu hỏi hoặc chọn gợi ý bên dưới. Mình sẽ tìm hiểu đủ thông tin trước khi đề xuất ngành học.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                for (final suggestion in suggestions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton.icon(
                      onPressed: () => onSuggestion(suggestion),
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: Text(suggestion),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        alignment: Alignment.centerLeft,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      itemCount: messages.length + (isSending ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) return const _LoadingBubble();
        return _MessageBubble(message: messages[index], onFollowUp: onFollowUp);
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.onFollowUp});

  final ChatMessage message;
  final ValueChanged<String> onFollowUp;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: message.hasRecommendations ? 1080 : 760,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            mainAxisAlignment: isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                const CircleAvatar(
                  backgroundColor: Color(0xFFDCDFFF),
                  child: Icon(Icons.school_rounded, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isUser
                            ? AppColors.primary
                            : AppColors.surfaceSoft,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomLeft: Radius.circular(isUser ? 20 : 5),
                          bottomRight: Radius.circular(isUser ? 5 : 20),
                        ),
                      ),
                      child: MarkdownBody(
                        data: message.text,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          p: TextStyle(
                            color: isUser ? Colors.white : AppColors.ink,
                            height: 1.5,
                            fontSize: 15.5,
                          ),
                          strong: TextStyle(
                            color: isUser ? Colors.white : AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                          listBullet: TextStyle(
                            color: isUser ? Colors.white : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                    if (message.hasRecommendations) ...[
                      const SizedBox(height: 14),
                      _CareerCards(
                        recommendations: message.recommendations,
                        onLearnMore: (career) => onFollowUp(
                          'Hãy giúp mình tìm hiểu thêm về ngành ${career.name}, '
                          'dựa trên những thông tin mình đã chia sẻ.',
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      _formatTime(message.timestamp),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

class _ConsultationProgress extends StatelessWidget {
  const _ConsultationProgress({required this.stage});

  final ConsultationStage stage;

  @override
  Widget build(BuildContext context) {
    final isComplete = stage == ConsultationStage.result;
    final currentStep = isComplete ? 5 : stage.step;
    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isComplete
                          ? Icons.check_circle_rounded
                          : Icons.explore_outlined,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isComplete
                            ? 'Đã hoàn tất hành trình tư vấn'
                            : 'Bước $currentStep/5 • ${stage.label}',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: isComplete ? 1 : currentStep / 5,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(99),
                  backgroundColor: AppColors.surfaceSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CareerCards extends StatelessWidget {
  const _CareerCards({
    required this.recommendations,
    required this.onLearnMore,
  });

  final List<CareerRecommendation> recommendations;
  final ValueChanged<CareerRecommendation> onLearnMore;

  void _showComparison(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980, maxHeight: 680),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'So sánh các ngành',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (
                            var index = 0;
                            index < recommendations.length;
                            index++
                          ) ...[
                            SizedBox(
                              width: 280,
                              child: _ComparisonColumn(
                                career: recommendations[index],
                              ),
                            ),
                            if (index < recommendations.length - 1)
                              const SizedBox(width: 14),
                          ],
                        ],
                      ),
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final useColumns =
            constraints.maxWidth >= 720 && recommendations.length > 1;
        final cardWidth = useColumns
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final career in recommendations)
              SizedBox(
                width: cardWidth,
                child: _CareerCard(
                  career: career,
                  onCompare: () => _showComparison(context),
                  onLearnMore: () => onLearnMore(career),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CareerCard extends StatelessWidget {
  const _CareerCard({
    required this.career,
    required this.onCompare,
    required this.onLearnMore,
  });

  final CareerRecommendation career;
  final VoidCallback onCompare;
  final VoidCallback onLearnMore;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFDDE1F7)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    career.name,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _FitBadge(percent: career.fitPercent),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: career.fitPercent / 100,
              minHeight: 6,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: AppColors.surfaceSoft,
            ),
            const SizedBox(height: 18),
            _CardSection(
              icon: Icons.favorite_outline_rounded,
              title: 'Vì sao phù hợp',
              child: Text(career.reason),
            ),
            _CardSection(
              icon: Icons.menu_book_outlined,
              title: 'Môn và kỹ năng cần chú trọng',
              child: _TagWrap(items: career.focusSubjects),
            ),
            _CardSection(
              icon: Icons.fact_check_outlined,
              title: 'Tổ hợp xét tuyển thường gặp',
              child: _TagWrap(items: career.admissionCombinations),
            ),
            _CardSection(
              icon: Icons.work_outline_rounded,
              title: 'Nghề nghiệp tương lai',
              child: _BulletList(items: career.careers),
            ),
            _CardSection(
              icon: Icons.warning_amber_rounded,
              title: 'Điểm cần cân nhắc',
              child: Text(career.challenge),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onCompare,
                  icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                  label: const Text('So sánh ngành'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onLearnMore,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: const Text('Tìm hiểu thêm'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FitBadge extends StatelessWidget {
  const _FitBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFE8F8F4),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          '$percent% phù hợp',
          style: const TextStyle(
            color: Color(0xFF087A68),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _CardSection extends StatelessWidget {
  const _CardSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          DefaultTextStyle(
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              height: 1.45,
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _TagWrap extends StatelessWidget {
  const _TagWrap({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final item in items)
          Chip(
            label: Text(item),
            visualDensity: VisualDensity.compact,
            backgroundColor: AppColors.surfaceSoft,
            side: BorderSide.none,
          ),
      ],
    );
  }
}

class _BulletList extends StatelessWidget {
  const _BulletList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  '),
                Expanded(child: Text(item)),
              ],
            ),
          ),
      ],
    );
  }
}

class _ComparisonColumn extends StatelessWidget {
  const _ComparisonColumn({required this.career});

  final CareerRecommendation career;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              career.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _FitBadge(percent: career.fitPercent),
            const SizedBox(height: 18),
            _ComparisonItem(label: 'Lý do', value: career.reason),
            _ComparisonItem(
              label: 'Môn/kỹ năng',
              value: career.focusSubjects.join(', '),
            ),
            _ComparisonItem(
              label: 'Tổ hợp',
              value: career.admissionCombinations.join(', '),
            ),
            _ComparisonItem(
              label: 'Nghề nghiệp',
              value: career.careers.join(', '),
            ),
            _ComparisonItem(label: 'Cân nhắc', value: career.challenge),
          ],
        ),
      ),
    );
  }
}

class _ComparisonItem extends StatelessWidget {
  const _ComparisonItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }
}

class _LoadingBubble extends StatelessWidget {
  const _LoadingBubble();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 18),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              backgroundColor: Color(0xFFDCDFFF),
              child: Icon(Icons.school_rounded, color: AppColors.primary),
            ),
            SizedBox(width: 10),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.all(Radius.circular(18)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: SizedBox(
                  width: 72,
                  child: LinearProgressIndicator(minHeight: 4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: const Color(0x223D2DD8),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: CallbackShortcuts(
                      bindings: {
                        const SingleActivator(LogicalKeyboardKey.enter): onSend,
                      },
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.newline,
                        decoration: const InputDecoration(
                          hintText: 'Nhập tin nhắn…',
                          helperText:
                              'Enter để gửi • Shift+Enter để xuống dòng',
                          prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Gửi tin nhắn',
                    onPressed: enabled ? onSend : null,
                    padding: const EdgeInsets.all(16),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel();

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    return ColoredBox(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: chat.isSending
                  ? null
                  : () {
                      chat.newChat();
                      Navigator.of(context).maybePop();
                    },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Cuộc trò chuyện mới'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Text(
              'LỊCH SỬ',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Expanded(
            child: chat.conversations.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Chưa có cuộc trò chuyện đã lưu.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: chat.conversations.length,
                    itemBuilder: (context, index) {
                      final conversation = chat.conversations[index];
                      final selected =
                          conversation.id == chat.activeConversationId;
                      return ListTile(
                        selected: selected,
                        selectedTileColor: AppColors.surfaceSoft,
                        leading: const Icon(Icons.chat_outlined),
                        title: Text(
                          conversation.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          tooltip: 'Xóa',
                          onPressed: () =>
                              chat.deleteConversation(conversation.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                        ),
                        onTap: () {
                          chat.loadConversation(conversation.id);
                          Navigator.of(context).maybePop();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _GuestBanner extends StatelessWidget {
  const _GuestBanner({required this.canSignIn, required this.onSignIn});

  final bool canSignIn;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon: Icons.cloud_off_outlined,
      message: 'Bạn đang dùng chế độ khách. Đăng nhập để lưu lịch sử.',
      action: TextButton(
        onPressed: canSignIn ? onSignIn : null,
        child: const Text('Đăng nhập'),
      ),
    );
  }
}

class _ConfigBanner extends StatelessWidget {
  const _ConfigBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) =>
      _Banner(icon: Icons.key_off_outlined, message: message);
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.canRetry,
    required this.onRetry,
    required this.onDismiss,
  });

  final String message;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => _Banner(
    icon: Icons.error_outline_rounded,
    message: message,
    color: Theme.of(context).colorScheme.errorContainer,
    action: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canRetry)
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        IconButton(
          tooltip: 'Đóng',
          onPressed: onDismiss,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.message,
    this.action,
    this.color = const Color(0xFFECEBFF),
  });

  final IconData icon;
  final String message;
  final Widget? action;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 19),
            const SizedBox(width: 9),
            Flexible(child: Text(message)),
            if (action != null) ...[const SizedBox(width: 8), action!],
          ],
        ),
      ),
    );
  }
}
