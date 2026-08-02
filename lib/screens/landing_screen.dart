import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../ui/app_theme.dart';
import '../widgets/brand_mark.dart';
import 'auth_dialog.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({
    super.key,
    required this.onStart,
    required this.onSuggestion,
  });

  final VoidCallback onStart;
  final ValueChanged<String> onSuggestion;

  static const suggestions = [
    (
      Icons.calculate_outlined,
      'Thế mạnh tự nhiên',
      'Tôi nên chọn ngành nào nếu thích Toán?',
    ),
    (
      Icons.route_outlined,
      'Lộ trình nghề nghiệp',
      'Các bước để trở thành lập trình viên?',
    ),
    (
      Icons.trending_up_rounded,
      'Tầm nhìn tương lai',
      'Những kỹ năng nào sẽ quan trọng trong tương lai?',
    ),
    (
      Icons.psychology_outlined,
      'Phát triển cá nhân',
      'Tính cách hướng nội phù hợp ngành gì?',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: Stack(
        children: [
          const Positioned(
            left: -160,
            top: -180,
            child: _DecorativeCircle(size: 470),
          ),
          const Positioned(
            right: -130,
            bottom: -170,
            child: _DecorativeCircle(size: 430),
          ),
          SafeArea(
            child: Column(
              children: [
                _LandingHeader(auth: auth),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Column(
                          children: [
                            const BrandMark(showName: false, size: 92),
                            const SizedBox(height: 26),
                            Text(
                              'NGƯỜI ĐỒNG HÀNH THÔNG MINH',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: AppColors.primary,
                                    letterSpacing: 2.2,
                                    fontWeight: FontWeight.w800,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 22),
                            Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(text: 'Khám phá '),
                                  TextSpan(
                                    text: 'tương lai',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  const TextSpan(text: ' của bạn\ncùng AI'),
                                ],
                              ),
                              style: Theme.of(
                                context,
                              ).textTheme.headlineLarge?.copyWith(fontSize: 52),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 650),
                              child: Text(
                                'Trò chuyện để hiểu rõ sở thích, thế mạnh và từng bước tìm ra hướng học tập phù hợp với chính bạn.',
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: AppColors.muted,
                                      fontSize: 18,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 38),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final columns = constraints.maxWidth >= 760
                                    ? 2
                                    : 1;
                                final width = columns == 2
                                    ? (constraints.maxWidth - 16) / 2
                                    : constraints.maxWidth;
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    for (final suggestion in suggestions)
                                      SizedBox(
                                        width: width,
                                        child: _SuggestionCard(
                                          icon: suggestion.$1,
                                          title: suggestion.$2,
                                          question: suggestion.$3,
                                          onTap: () =>
                                              onSuggestion(suggestion.$3),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 38),
                            FilledButton.icon(
                              onPressed: onStart,
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                              ),
                              label: const Text('Bắt đầu trò chuyện'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(320, 64),
                                elevation: 8,
                                shadowColor: const Color(0x553D2DD8),
                                shape: const StadiumBorder(),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              auth.isSignedIn
                                  ? 'Lịch sử sẽ được lưu vào tài khoản của bạn.'
                                  : 'Bạn có thể trò chuyện ngay — đăng nhập khi muốn lưu lịch sử.',
                              style: const TextStyle(color: AppColors.muted),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LandingHeader extends StatelessWidget {
  const _LandingHeader({required this.auth});

  final AuthProvider auth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        children: [
          const BrandMark(size: 42),
          const Spacer(),
          if (auth.isSignedIn) ...[
            Flexible(
              child: Text(
                'Xin chào, ${auth.displayName}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Đăng xuất',
              onPressed: auth.isBusy ? null : auth.signOut,
              icon: const Icon(Icons.logout_rounded),
            ),
          ] else
            OutlinedButton.icon(
              onPressed: auth.isConfigured
                  ? () => showAuthDialog(context)
                  : null,
              icon: const Icon(Icons.person_outline_rounded),
              label: const Text('Đăng nhập'),
            ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.icon,
    required this.title,
    required this.question,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String question;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCDFFF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      question,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 15),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFECEBFF),
      ),
    );
  }
}
