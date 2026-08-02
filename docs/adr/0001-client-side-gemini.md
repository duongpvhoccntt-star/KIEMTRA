# Gọi Gemini trực tiếp từ Flutter Web

Ứng dụng gọi Gemini REST API trực tiếp và nhận `GEMINI_API_KEY` qua `String.fromEnvironment` để đúng yêu cầu triển khai GitHub Pages. Vì giá trị compile-time có thể bị trích xuất khỏi JavaScript công khai, chủ dự án phải giới hạn quota và xoay vòng key; một backend proxy an toàn hơn được chủ động hoãn lại.
