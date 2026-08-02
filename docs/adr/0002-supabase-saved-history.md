# Chỉ tài khoản Supabase lưu lịch sử

Khách được dùng chatbot ngay mà không cần đăng nhập, nhưng chỉ tài khoản email Supabase mới lưu nhiều cuộc trò chuyện. Khi khách đăng nhập sau khi đã trò chuyện, hội thoại hiện tại được chuyển vào lịch sử của tài khoản; RLS giới hạn dữ liệu theo `auth.uid()`.
