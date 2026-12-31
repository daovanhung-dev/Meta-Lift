# Ghi chú Nghiên cứu & Triển khai sau — Gọi điện VoIP & Ghi âm cuộc gọi (`HO-10` / `SCP-03`)

- **Ngày ghi nhận:** 2026-12-31
- **Trạng thái ở bản v1:** `DEFERRED / RESEARCHING` (theo quyết định `SCP-03` trong [forms.md](../reviews/finish/B/forms.md)).
- **Hành vi hiện tại ở v1:** Màn hình [voice_call/screen.dart](../../mobile/lib/modules/shared/voice_call/screen.dart) mở ứng dụng gọi điện mặc định của điện thoại (`tel:`). Sale và Kỹ thuật kết hợp nhắn tin nội bộ (chat) + ghi chú/tải bằng chứng chăm sóc để AI phân tích.

## Điểm chạm trong tài liệu & mã nguồn
- **BD gốc:** [0.bd.md](../bd/0.bd.md) mục B.1 (lưu cuộc gọi/tin nhắn Sale và chấm điểm) và mục C.5 (Khách hàng gọi thợ qua app và ghi âm).
- **UI Mobile:** `mobile/lib/modules/shared/voice_call/` (`controller.dart`, `model.dart`, `screen.dart`), route `/shared/call` tại [router.dart](../../mobile/lib/core/router.dart).
- **Backend liên quan:** `lead_communications` (lưu hội thoại chăm sóc Sale) và `media_assets` (lưu tệp đa phương tiện kèm access control ngắn hạn).

## Kiến trúc đề xuất khi triển khai giai đoạn sau
1. **Lựa chọn nhà cung cấp tổng đài / VoIP:** So sánh SIP/Cloud PBX nội địa (Stringee, OmiCall, FPT/Viettel SIP Trunk) hoặc WebRTC tự host (LiveKit/Asterisk) theo chi phí/phút, chất lượng sóng di động Việt Nam và webhook ghi âm.
2. **Cơ sở dữ liệu cần bổ sung:** Bảng `call_sessions` (`id`, `caller_id`, `callee_id`, `lead_id`/`project_id`, `provider_call_id`, `direction`, `status`, `started_at`, `ended_at`, `duration_seconds`, `recording_media_ref`, `consent_recorded_at`).
3. **Đồng thuận & Pháp lý (`OI-Q02`):** Phát âm báo *"Cuộc gọi đang được ghi âm để phục vụ chất lượng dịch vụ"* và lưu `consent_recorded_at` trước khi bật ghi âm; giới hạn quyền nghe lại bản ghi âm chỉ cho Admin toàn cục / Quản lý Sale phụ trách và không cho phép tải công khai.
4. **Pipeline AI:** Tích hợp Speech-to-Text tiếng Việt (Whisper nội bộ hoặc API đối tác) đổ bản chép lời vào `lead_communications` để tái sử dụng nguyên luồng Ollama chấm điểm hiện có.
5. **Quyền Mobile (Android/iOS):** Bổ sung `RECORD_AUDIO` / `CallKit` (iOS) / `ConnectionService` (Android) cùng cập nhật mô tả quyền trong `Info.plist` và `AndroidManifest.xml`.
