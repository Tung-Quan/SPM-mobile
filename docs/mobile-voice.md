# Nhập và đọc giọng nói trên mobile

## Cách dùng

1. Đăng nhập student hoặc lecturer, mở **Thêm → Trợ lý hướng dẫn**.
2. Chọn **Tiếng Việt** hoặc **English**. Cùng lựa chọn dùng cho STT và TTS, không dịch nội dung câu trả lời.
3. Bấm nút micro. Ở lần đầu, tự cấp quyền microphone (và Speech Recognition trên iOS) nếu muốn dùng tính năng này.
4. Nói một câu ngắn. Bản chép lời thay thế phần đang chọn trong ô câu hỏi; các kết quả tạm không bị nối lặp. Bấm micro/dừng để kết thúc. Giới hạn câu hỏi là 1000 ký tự.
5. Đọc lại, sửa bằng bàn phím, rồi bấm **Gửi câu hỏi**. App không tự gửi bản chép lời.
6. Bấm **Đọc câu trả lời** bên dưới một câu trả lời. Bấm **Dừng đọc** hoặc nút dừng chung để ngừng. Không tự phát khi có câu trả lời mới.
7. Rời Trợ lý, đưa app xuống nền, xóa hội thoại hoặc gửi câu hỏi mới đều dừng giọng nói. Mở lại Trợ lý cần bấm micro/đọc lại.

## Lỗi có thể tự xử lý

- Không cấp quyền: tiếp tục nhập bàn phím, hoặc tự mở Settings của thiết bị → ứng dụng SPM → Permissions để cấp lại. App không tự thay đổi quyền.
- Thiếu nhận dạng/giọng đọc Việt: cài ngôn ngữ/dịch vụ Speech Recognition hoặc Text-to-speech của hệ điều hành; có thể chọn English nếu thiết bị hỗ trợ.
- Không nghe rõ, timeout hoặc mất mạng: bấm micro thử lại. Phần chữ đã nhận được vẫn có thể sửa. Dịch vụ của hệ điều hành có thể cần Internet và xử lý âm thanh ngoài thiết bị; app không tải file ghi âm lên backend SPM.
- Giọng đọc chỉ đọc nội dung trả lời, tiêu đề và ghi chú; không đọc nguyên URL nguồn. Không đọc tự động để tránh xung đột với TalkBack/VoiceOver.

## Kiến trúc

- `lib/core/voice/voice_engine.dart`: adapter cho [speech_to_text 7.5.0](https://pub.dev/packages/speech_to_text) và [flutter_tts 4.2.5](https://pub.dev/packages/flutter_tts). Dùng recognition service/TTS engine của thiết bị; không thêm API key hay speech endpoint.
- `voice_controller.dart`: trạng thái idle/preparing/listening/speaking, lựa chọn ngôn ngữ, mutual exclusion giữa nhận và phát âm, hủy callbacks muộn bằng generation.
- `dictation_edit.dart`: thay selection từ cùng bản gốc cho mọi partial result, giữ nguyên phần chữ xung quanh.
- `AssistantScreen`: giữ tương tác người dùng, lifecycle stop và nút thao tác. Bản chép lời chỉ trở thành API request khi người dùng gửi như câu hỏi thông thường.
- Android: `RECORD_AUDIO`, package queries cho RecognitionService và TTS_SERVICE. Không yêu cầu Bluetooth, không có nghe nền.
- iOS: hai usage descriptions cho microphone và speech recognition. Native iOS chưa build/test trên máy Windows.

## Xác minh

Trên Windows, dùng `./scripts/build-android.ps1 -ApiBaseUrl https://YOUR-STAGING-HOST`
(thêm `-Release -SplitPerAbi` nếu cần APK release). Script tắt hai target desktop
chỉ trong process build Android, chạy `pub get --enforce-lockfile` thành công rồi
mới build. Không tiếp tục build với plugin registrant cũ nếu `pub get` thất bại
do symlink; việc đó có thể tạo APK thiếu registration native dù Gradle vẫn pass.

- Flutter analyze, toàn bộ tests; regression mới cho permission denial, missing locale/voice, partial edit, callbacks sau cancel/dispose, dừng khi background, gửi câu hỏi có xác nhận và đọc/dừng.
- Android debug APK build và cài trên Medium Phone. Hai service Recognition và Google TTS được package manager phát hiện. Native integration test `integration_test/voice_platform_test.dart` **pass** trên Medium Phone: plugin thật được đăng ký, giọng `en-US` khả dụng và utterance hoàn tất. Điều đó chưa chứng minh microphone đã nhận dạng lời nói thật hoặc người nghe chấp nhận chất lượng âm thanh.
- Chạy lại native smoke khi có thiết bị: `flutter test --no-pub integration_test/voice_platform_test.dart -d emulator-5554`. Thiết bị cần cài giọng English; test không xin quyền micro.
- Chưa xác nhận chất lượng STT bằng giọng người thật hay chất lượng nghe TTS trên thiết bị vật lý. Không coi kết quả widget fake engine là native audio pass.
- Flutter SDK hiện cảnh báo `flutter_tts` còn dùng Kotlin Gradle Plugin; build Android hiện vẫn thành công. Cần kiểm tra bản plugin mới khi nâng Flutter sang phiên bản buộc Built-in Kotlin.

Xem [bảng đối chiếu từng màn hình](qa/2026-12-07-web-mobile-screen-audit.md).
