import 'package:career_bot/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hiển thị landing page và mở màn hình chat', (tester) async {
    await tester.pumpWidget(const ScholarBotApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('Khám phá'), findsWidgets);
    expect(find.text('Bắt đầu trò chuyện'), findsOneWidget);

    await tester.ensureVisible(find.text('Bắt đầu trò chuyện'));
    await tester.tap(find.text('Bắt đầu trò chuyện'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Chào bạn!'), findsOneWidget);
    expect(find.textContaining('Nhập tin nhắn'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsWidgets);
  });
}
