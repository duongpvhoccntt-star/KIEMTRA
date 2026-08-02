# ScholarBot AI

Chatbot AI bằng Flutter dành cho học sinh THPT Việt Nam. Ứng dụng đặt câu hỏi để tìm hiểu sở thích, môn học thế mạnh, tính cách, năng lực và điều kiện học tập trước khi gợi ý 2–3 ngành phù hợp.

Trang dự kiến: <https://duongpvhoccntt-star.github.io/KIEMTRA/>

## Chức năng

- Landing page và giao diện chat hiện đại, responsive trên máy tính lẫn điện thoại.
- Bubble riêng cho học sinh và ScholarBot, hỗ trợ Markdown.
- Enter để gửi, Shift+Enter để xuống dòng, tự cuộn và khóa gửi khi đang chờ.
- Câu hỏi gợi ý, trạng thái loading và thông báo lỗi thân thiện.
- Tư vấn theo từng bước: sở thích → môn thế mạnh → tính cách → môi trường mong muốn → điều kiện và định hướng.
- Kết quả hiển thị bằng card riêng cho từng ngành, có mức độ phù hợp, môn/kỹ năng, tổ hợp xét tuyển, nghề nghiệp và điểm cần cân nhắc.
- Có nút so sánh các ngành và yêu cầu AI phân tích sâu hơn một ngành.
- Gemini `gemini-3.5-flash`, gửi lịch sử đúng role `user`/`model` và system prompt hướng nghiệp tiếng Việt.
- Khách có thể trò chuyện ngay; đăng nhập email Supabase để lưu nhiều cuộc trò chuyện.
- Tự đồng bộ cuộc trò chuyện của khách sau khi đăng nhập.
- GitHub Actions tự kiểm tra, build và deploy GitHub Pages khi push lên `main`.

## Yêu cầu

- Flutter stable và Dart tương ứng.
- Gemini API key.
- Supabase publishable key của project `pxmphdmzpqkuzjwmfuhd` nếu cần đăng nhập/lưu lịch sử.

## Tạo Gemini API key

1. Mở [Google AI Studio](https://aistudio.google.com/app/apikey).
2. Chọn hoặc tạo Google Cloud project rồi chọn **Create API key**.
3. Không ghi key vào source, README, ảnh chụp hoặc commit.
4. Nên đặt quota/spend cap và xoay vòng key nếu nghi ngờ bị lộ.

> GitHub Pages là web tĩnh. Giá trị `--dart-define` được nhúng vào JavaScript build và không thể giữ bí mật tuyệt đối. Phiên bản này gọi Gemini trực tiếp để đúng yêu cầu bài; production nên chuyển lời gọi qua backend/Edge Function.

## Chạy local

```bash
flutter pub get
flutter run -d chrome --dart-define=GEMINI_API_KEY=YOUR_API_KEY
```

Lệnh trên chạy chế độ khách. Để bật Supabase Auth và lưu lịch sử, lấy **Publishable key** tại Supabase Dashboard → Project Settings → API rồi chạy:

```bash
flutter run -d chrome --dart-define=GEMINI_API_KEY=YOUR_API_KEY --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Project URL mặc định là `https://pxmphdmzpqkuzjwmfuhd.supabase.co`. Có thể ghi đè bằng `--dart-define=SUPABASE_URL=...`.

## Cấu hình Supabase

### Database

Migration tại `supabase/migrations/20260802000000_create_chat_history.sql` tạo bảng `conversations`, `messages`, index và RLS. Migration `20260802033000_add_message_metadata.sql` bổ sung metadata JSON để lưu giai đoạn tư vấn và các card ngành. Nếu Supabase CLI đã đăng nhập:

```bash
supabase link --project-ref pxmphdmzpqkuzjwmfuhd
supabase db push
```

Nếu CLI hỏi database password, dùng password trong Supabase Dashboard → Project Settings → Database.

### Đăng ký không xác nhận email

Trong Supabase Dashboard:

1. Mở **Authentication → Sign In / Providers → Email**.
2. Bật email/password và **Allow new users to sign up**.
3. Tắt **Confirm email** rồi lưu.
4. Không cần bật Google, Apple hoặc Anonymous Sign-Ins.

RLS chỉ cho tài khoản đã đăng nhập đọc/ghi dữ liệu có `user_id` của chính họ. Họ tên được lưu trong user metadata của Supabase Auth.

## Kiểm tra chất lượng

```bash
dart format .
flutter analyze
flutter test
flutter build web --release --base-href /KIEMTRA/ --dart-define=GEMINI_API_KEY=FAKE_KEY
```

## GitHub Secrets và Pages

Đặt Gemini secret bằng đúng lệnh:

```bash
gh secret set GEMINI_API_KEY --repo duongpvhoccntt-star/KIEMTRA
```

Đặt thêm Supabase publishable key để bật đăng nhập trên bản deploy:

```bash
gh secret set SUPABASE_PUBLISHABLE_KEY --repo duongpvhoccntt-star/KIEMTRA
```

CLI sẽ yêu cầu nhập giá trị an toàn từ stdin; không đặt key trực tiếp trong câu lệnh.

Sau đó:

1. Push branch `main` lên GitHub.
2. Mở repository **Settings → Pages**.
3. Tại **Build and deployment**, chọn **Source: GitHub Actions**.
4. Theo dõi workflow **Deploy Flutter web to GitHub Pages** trong tab Actions.
5. Mở <https://duongpvhoccntt-star.github.io/KIEMTRA/> sau khi job deploy thành công.

```bash
git push origin main
```

## Cấu trúc chính

- `lib/services/gemini_service.dart`: Gemini REST API, system prompt, history, timeout và lỗi.
- `lib/models/consultation_stage.dart`: các bước thu thập thông tin hướng nghiệp.
- `lib/models/career_recommendation.dart`: dữ liệu có cấu trúc của một card ngành.
- `lib/services/supabase_service.dart`: lưu/tải/xóa lịch sử.
- `lib/providers/`: trạng thái đăng nhập và hội thoại.
- `lib/screens/`: landing, đăng nhập/đăng ký và chat responsive.
- `supabase/migrations/`: schema database và RLS.
- `.github/workflows/deploy-pages.yml`: CI/CD GitHub Pages.
