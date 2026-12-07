# Đối chiếu web và mobile — 07/12/2026

## Nguồn và phạm vi

- Web: [Actions run 47481464790](https://github.com/SPM-Specialized-Project/SPM-frontend/actions/runs/47481464790), revision `2d721f0aa466d3f7b49b20cc21d6360b424c9904`, lần chạy lại kết thúc ngày 07/12/2026.
- Staging tại lúc kiểm tra: `https://may-guns-academics-remarkable.trycloudflare.com` (Quick Tunnel có thể thay đổi).
- Artifact `spm-e2e-47481464790`: **33 expected, 0 unexpected, 0 flaky, 0 skipped**. E2E bao phủ đăng nhập, dashboard, roster/RBAC, publish assignment, autosave/conflict, run và submit CodePulse. Không bao phủ đầy đủ lịch, đăng ký, thư viện, hồ sơ, báo cáo hay speech mobile.
- Đối chiếu source: 30 đường dẫn trong `SPM-frontend/frontend/src/routeTree.gen.ts` với `docs/mobile-route-coverage.md`, các repository và màn hình Flutter hiện có. Đây không phải chứng nhận tương đương mọi chức năng.
- Cột “Web trực tiếp” chỉ xác nhận trang đã được mở/đọc bằng browser với tài khoản fixture student/coordinator trong lượt này. Không ngụ ý mutation, lưu dữ liệu, mọi vai trò hoặc mọi trạng thái đều đã được manual test.
- Mobile: Android Medium Phone; các kiểm tra tự động Flutter dùng API giả ở ranh giới repository/platform. Các trạng thái native cần được phân biệt với kiểm tra giả lập trong test.
- Kiểm tra local cuối: analyze sạch, **131 Flutter tests pass**, APK debug cài được. Native TTS integration test thật trên Medium Phone **1 pass** (giọng English, utterance hoàn tất). Các màn login, courses, More và assistant đã mở trực tiếp trên Medium Phone. STT lời nói thật và native iOS vẫn chưa xác minh.

## Từng đường dẫn

| Web route | Web trực tiếp | Màn mobile / đối chiếu source và giới hạn |
| --- | --- | --- |
| `/` | Chuyển đến login khi chưa đăng nhập | Auth gate khôi phục phiên rồi vào tab Khóa học. |
| `/login` | Đăng nhập student/coordinator thành công | `LoginScreen`, API login và secure storage; không có nút OAuth giả. |
| `/dashboard` | Student hiển thị 3 khóa | `StudentCoursesScreen` / tutor / manager theo role; mobile đã mở và thấy 3 khóa cùng account. |
| `/course` | Alias theo source; chưa mở riêng | Cùng tab Khóa học; không có deep link web tương ứng. |
| `/course/$id` | Mở DSA 13, có overview và CodePulse entry | `StudentCourseDetailScreen`, `TutorCourseDetailScreen`, `ManagerCourseDetailScreen`; quyền và nội dung lấy API. Một phần tài liệu web là dữ liệu mẫu do backend trả. |
| `/course/$id/roster` | DSA 13 hiển thị 5 ACTIVE, 1 REVOKED | Tab Danh sách lớp; student chỉ đọc, lecturer mutation theo permission. Không xác minh thêm/xóa thành viên trên mobile trong lượt này. |
| `/course/$id/rating` | Student mở form đánh giá | Mobile student lưu đánh giá cục bộ theo tài khoản; tutor dùng API phản hồi có revision. Không coi đánh giá student là đồng bộ server. |
| `/course/$id/rating/$ratingid/$index` | Chưa có đánh giá mới để mở | Mobile mở chi tiết đánh giá cục bộ của chính student. Source checked; chưa manual. |
| `/course/$id/submissions` | DSA 13 có một bài nộp/điểm 8.5 | `StudentSubmissionsScreen` / `TutorSubmissionsScreen`, scoped API. Chưa chấm/nộp mới trên mobile. |
| `/course/$id/$name` | Chưa mở assignment filter riêng | Bộ lọc theo assignment ID trong danh sách bài nộp; source checked. |
| `/course/$id/$name/$stuname` | Chưa mở chi tiết bài nộp | Chi tiết/review bản ghi được chọn; API quyết định quyền; source checked. |
| `/course/$id/stastical` | Trang mở; student hiển thị các bộ đếm 0 dù roster có dữ liệu | Mobile Tiến độ cá nhân; tutor thống kê từ điểm API trả về. Không sao chép các bộ đếm/đồ thị mẫu của web. |
| `/schedule` | Calendar tuần 07–13/12/2026 mở | Mobile agenda/tháng theo identity; không dùng nút đổi role để cấp quyền. |
| `/schedule/$id` | Chưa mở buổi cụ thể | Mobile chi tiết session và actions theo permission; source checked. |
| `/schedule/request` | Chưa đăng nhập lecturer để mở form | Tutor/manager tạo session qua `POST /api/sessions`; source checked, chưa tạo mới. |
| `/schedule/request/new` | Form new/makeup/absence mở | Mobile hỗ trợ draft cục bộ; API `/api/session-requests` thiếu trên staging, không báo gửi thành công. |
| `/schedule/history` | Hiển thị 3 yêu cầu lịch cũ trên web | Mobile tải sessions riêng; request history cần API còn thiếu. Không lấy dữ liệu local web làm dữ liệu server. |
| `/schedule/history/$id` | Chưa mở request cụ thể | Mobile sheet chi tiết session/request; request phụ thuộc API còn thiếu. |
| `/register-session` | **Student crash**: `Cannot read properties of undefined (reading 'name')`; coordinator mở form tạo khóa được | Mobile form theo role riêng trong registrations/course requests; không dùng `FormDropdown` của React. Chưa gửi đăng ký mới trong lượt này. |
| `/registration-history` | Student có đăng ký Operating System Approved | Mobile danh sách API own/management; source checked. |
| `/overview` | Coordinator mở bảng tiêu chí ghép lớp | `ManagerMatchingScreen` đối chiếu tiêu chí; không tuyên bố AI/persisted assignment. Chưa xác minh assignment mới. |
| `/library` | Landing tìm kiếm mở | `LibraryScreen` catalog mẫu được ghi nhãn; chưa có API thư viện thật. |
| `/library/$query` | Tìm algorithm có 6 kết quả mẫu | Mobile kết quả/chi tiết mẫu tương ứng; không xác nhận tồn kho hay mượn sách thật. |
| `/profile` | Mở được nhưng nội dung vẫn là hồ sơ mẫu | Mobile hiển thị identity trong phiên, không tự tạo dữ liệu cá nhân/profile-edit API. Nút logout web ở trang này không điều hướng trong lần kiểm tra. |
| `/profile/$id` | Chưa mở hồ sơ người khác | Mobile chỉ hiển thị trường do roster/submission API cho phép; chưa manual. |
| `/statistical` | Coordinator mở danh sách, có timestamp mẫu 2024 | Mobile manager course list lấy API; không sao chép timestamp mẫu. |
| `/statistical/overview` | Coordinator mở danh sách 13 khóa | `ManagerStatisticsOverviewScreen`, tổng hợp trường dữ liệu API hiện có; chưa chứng minh endpoint aggregate. |
| `/statistical/reports` | Web hiển thị dashboard biểu đồ/số liệu mẫu | `ManagerReportsScreen`, đếm courses/sessions/registrations thực API trả; không giả lập báo cáo grades/period. |
| `/statistical/$id` | Coordinator mở báo cáo DSA 13 có 5 thành viên | Mobile report detail từ API, liên kết course; source checked. |
| `/system-monitoring` | Chưa mở bằng admin | Mobile `BackendStatusScreen` kiểm tra `/api/health`; không có CPU/RAM/logs server contract. |

## Các màn ngoài route web

- CodePulse nằm trong course 13: workspace, classroom monitoring, live code, issue inspection/notifications và admin semesters/classrooms dùng `/api/codepulse/*`. Các chức năng này có kiểm tra contract/widget hiện hữu; không suy diễn 33 E2E web thành manual pass mọi màn native.
- Trợ lý: student/lecturer → Thêm → Trợ lý hướng dẫn. Bổ sung STT/TTS trong PR này. Trợ lý giữ nguyên cách gọi backend và local retrieval fallback, không thực hiện mutation thay người dùng.
- Tin nhắn: dịch vụ chat chưa được tích hợp. Thư viện/chat mẫu không phải tính năng server đã hoàn tất.
- TSSA: không thuộc 30 web route. `/api/v1/*` chưa có trong backend staging được đối chiếu; màn unavailable vẫn phải được giữ.

## Vấn đề còn mở

1. Web student `/register-session` crash khi mở trực tiếp. Cần sửa form React và thêm regression test cho trạng thái course store chưa tải; PR speech mobile không sửa web.
2. Web `/profile` hiển thị hồ sơ mẫu và logout không chuyển trang trong lần kiểm tra. Không dùng làm mẫu identity cho mobile.
3. `/api/session-requests`, live library catalog, chat service, profile-edit và báo cáo aggregate vẫn là khoảng trống contract. Không thể xác nhận parity bằng screenshot.
4. Nhận giọng thật qua microphone và độ rõ/đúng của giọng đọc cần người dùng xác nhận trên thiết bị có quyền và ngôn ngữ đã cài. Test với fake platform không chứng minh chất lượng nhận dạng âm thanh.

Hướng dẫn thử tính năng mới: [mobile-voice.md](../mobile-voice.md).
