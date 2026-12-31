---
name: metalift-design-system
description: >-
  Hệ thống thiết kế nội bộ của Meta Lift dựa trên Apple Liquid Glass (iOS 26 /
  macOS 26 HIG + tinh chỉnh đọc 2026) cho Flutter Mobile, Tablet và Web PWA.
  Bắt buộc nạp skill này mỗi khi xây dựng màn hình mới, chỉnh sửa UI/UX, tạo
  component dùng chung hoặc review giao diện Meta Lift để giữ đồng nhất thiết
  kế, hiệu năng POCO C40 và khả năng truy cập.
---

# Meta Lift Design System — Apple Liquid Glass

Toàn bộ giao diện Meta Lift (`mobile/lib/`) sử dụng **một Design System tập trung duy nhất** tại `mobile/lib/design_system/design_system.dart`. Tuyệt đối không tạo lại token cục bộ, không hardcode `Color(0x...)` ngoài `lib/design_system/tokens/` và không tái sử dụng widget UI cũ.

## 1. Kiến trúc 12 phân hệ (`mobile/lib/design_system/`)

1. **Tokens (`tokens/`):**
   - `ml_colors.dart`: 4 bảng màu độc lập `light`, `dark`, `highContrastLight`, `highContrastDark`. Mọi cặp chữ chính/phụ, accent và trạng thái đều đạt tương phản tối thiểu **4.5:1**.
   - `ml_typography.dart`: thang chữ chuẩn Apple iOS 26 (`largeTitle` 34pt → `caption2` 11pt), sàn tối thiểu **11pt**, chỉ dùng weight `Regular (400)` → `Bold (700)` (cấm `w100`–`w300`), dùng `.tabular` cho mọi số tiền VND, KPI, bước và thời điểm.
   - `ml_spacing.dart`: lưới 4pt/8pt (`xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=20`, `xxl=24`), padding ngang thích ứng theo viewport, vùng chạm tối thiểu `44×44pt`.
   - `ml_shapes.dart`: `RoundedSuperellipseBorder` đồng tâm (pill, card 18, panel 24, control 14).
   - `ml_motion.dart`: curve `easeOut` / `springThumb`, tự rút về `Duration.zero` khi bật Reduce Motion.
2. **Theme & Preferences (`theme/`):**
   - `ml_theme_extension.dart`: truy cập qua `context.ml` (`context.ml.colors`, `context.ml.typography`, `context.ml.isDark`).
   - `ml_theme.dart`: `MlThemeFactory.light()`, `dark()`, `highContrastLight()`, `highContrastDark()`.
   - `ml_appearance_preferences.dart` & `ml_design_scope.dart`: lưu chế độ giao diện (`system/light/dark`) và chất lượng kính (`auto/full/reducedTransparency`) cục bộ qua `SharedPreferences`.
3. **Materials & Refraction (`materials/` + `shaders/`):**
   - `shaders/liquid_glass_refraction.frag`: GLSL SDF refraction theo hình dạng bo góc thực + tán sắc RGB nhẹ + xử lý Y-flip cho Impeller OpenGLES.
   - `ml_glass_capabilities.dart`: tự chọn 3 tầng hiệu năng:
     - **Tier 1 (`refraction`)**: `ui.ImageFilter.shader` + blur + viền 135° + sheen.
     - **Tier 2 (`blur`)**: `BackdropFilter.grouped` có giới hạn sigma thấp trên Android phổ thông (POCO C40 / Mali-G52) + viền 135° + sheen.
     - **Tier 3 (`opaqueFallback`)**: bề mặt mờ đặc tương phản cao khi bật Reduce Transparency, High Contrast hoặc thiết bị không hỗ trợ blur.
   - `ml_liquid_glass.dart`: `MlGlassSurface` với 3 biến thể `regular`, `text` (tăng độ đục cho chữ ở sheet/sidebar/bar), `clear` (kèm lớp làm tối **35%** khi nổi trên ảnh/media).
   - `ml_ambient_ground.dart`: nền gradient ambient phủ tràn 100% viewport (`SizedBox.expand`), tắt khi High Contrast.
   - `ml_scroll_edge.dart` & `ml_background_extension.dart`: hiệu ứng hòa tan mép cuộn dưới toolbar/tab bar và mở rộng nền phía sau sidebar.
4. **Layout & Navigation (`layout/`, `navigation/`):**
   - `MlPageScaffold`: khung trang duy nhất cho mọi màn (toolbar kính nổi, `MlScrollEdgeEffect`, kéo xuống làm mới, thanh hành động kính `stickyBottom`).
   - `MlSectionHeader`: tiêu đề sentence case (không viết hoa toàn bộ dãn chữ).
   - `MlWorkspaceShell`: điều hướng thống nhất cho cả 4 vai trò (Admin, Sale, Kỹ thuật, Khách hàng) — Floating Liquid Glass Capsule Tab Bar trên điện thoại và Edge-to-Edge Glass Sidebar trên Tablet/Web.
5. **Shared UI Components (`components/`):**
   - `MlCard`, `MlHeroCard`, `MlInsetGroup`, `MlListRow`, `MlKeyValueRow` (100% bề mặt đặc, không dùng glass).
   - `MlButton` (`primary`, `secondary`, `tonal`, `ghost`, `glass`, `destructive`), `MlIconChip` (`>= 44×44pt`, `clearOverMedia`).
   - `MlStatusBadge` & `mlStatusKindFrom` (luôn ghép icon + màu + chữ), `MlBanner`.
   - `MlMetricTile`, `MlMetricGrid`, `MlAdaptiveTable`.
   - `MlTextField`, `MlSearchField`, `MlSegmentedControl`, `MlFilterBar`.
   - `MlChecklistTile`, `MlChecklistGroup`, `MlStepProgressBar`, `MlStarRatingInput`.
   - `MlTimeline`, `MlAvatar`, `MlBrandMark`, `showMlPhotoLightbox`.
   - `showMlGlassSheet`, `MlAlertDialog`, `showMlConfirmDialog`, `MlGlassMenuButton`, `showMlToast`.
   - `MlLoadingState`, `MlEmptyState`, `MlErrorState`.

## 2. Nguyên tắc bắt buộc (Không thương lượng)

1. **Tách bạch 2 lớp tuyệt đối:**
   - **Content Layer (đặc):** mọi card nội dung, biểu mẫu, checklist, danh sách, bảng dữ liệu, bong bóng chat PHẢI dùng `MlCard` / `MlInsetGroup` nền đặc — **tuyệt đối không dùng `MlGlassSurface`**.
   - **Functional Layer (Liquid Glass):** chỉ dùng `MlGlassSurface` cho tab bar, sidebar, toolbar chip, bottom sheet, thanh hành động cố định đáy, thanh soạn tin nhắn và điều khiển trên ảnh (`clearOverMedia`).
2. **Tiết chế màu nhấn:** tối đa **1 nút `primary`/`tinted`** trên mỗi thanh công cụ. Nhấn bằng màu nền nút, không tô màu chữ rời rạc (ngoại lệ duy nhất là tab đang chọn trong tab bar).
3. **Màu thương hiệu & Ngữ nghĩa:**
   - Interactive accent: Apple System Blue tương phản cao (`#0066CC` Light / `#4DA3FF` Dark).
   - Meta Lift Signature Gold (`#C27D00` Light / `#F5B82E` Dark): chỉ dành cho Brand Mark, đánh giá sao, badge đặc biệt và spotlight.
   - Hành động phá hủy (Đăng xuất, Xóa, Từ chối, Khóa tài khoản): bắt buộc dùng `MlButtonVariant.destructive` hoặc `MlMenuItem(destructive: true)`.
4. **Đường kẻ & Chữ:**
   - Dùng hairline `colors.separator` (0.5px), không vẽ viền xám đặc 1px kiểu web cũ.
   - Tiêu đề luôn viết thường theo câu (sentence case), không dùng nhãn viết hoa dãn chữ.
   - Cấm tuyệt đối font weight `< w400` và cỡ chữ `< 11pt`.
   - Trong cùng một nhóm danh sách/menu: hoặc mọi mục đều có icon, hoặc không mục nào có.
5. **Dark Mode chuẩn Apple:**
   - Tách rõ nền đáy `colors.ground` (`#131316`) với card nổi `colors.surface` (`#1D1D21`) — không dùng đen tuyền `#000000` cho Dark Mode thường.
   - Khi pha màu nền container mềm (như `MlBanner`), dùng trực tiếp `Color.alphaBlend(softToken, colors.surface)` — **không** ghi đè `.withValues(alpha: ...)` lên token `*Soft` vì token Dark Mode đã hiệu chỉnh alpha sẵn.
6. **Hiệu năng trên POCO C40 (Mali-G52, 3.5 GB RAM):**
   - Không đặt `BackdropFilter` bên trong `ListView.builder` / hàng cuộn lặp.
   - Luôn bọc nhóm nút kính cùng hàng trong `BackdropGroup` và truyền `useBackdropGroup: true`.
   - Không thêm animation blur lặp vô hạn.
7. **Quy tắc kiến trúc Meta Lift:**
   - Không dùng Riverpod hay `ChangeNotifier` cho UI state; dùng `StatefulWidget` + `setState()`, constructor injection, và giữ nguyên API contract/RBAC.
   - Không hiển thị chuỗi kỹ thuật nội bộ (UUID thô, tên endpoint, câu `"Backend chưa có API..."`) làm nội dung chính của màn người dùng cuối.

## 3. Checklist rà soát trước khi merge PR giao diện

Chạy bộ kiểm tra sau trong thư mục `mobile/`:

```bash
dart format --output=none --set-exit-if-changed .
grep -rn "Color(0x" lib/ | grep -v "lib/design_system/tokens/" | grep -v "lib/core/constants/app_colors.dart"
grep -rnE "FontWeight\.w(100|200|300)" lib/
flutter analyze
flutter test
```

Xác nhận bằng mắt trên cả **Light Mode**, **Dark Mode** và **Giảm kính (Reduce Transparency)**:
- Không có card nội dung nào bị làm mờ kính.
- Mọi nút đều có phản hồi nhấn (`MlPressable`) và vùng chạm `>= 44×44pt`.
- Banner/Badge/Input đều dễ đọc (>= 4.5:1) ở cả Light và Dark Mode.
- Nền `MlAmbientGround` phủ kín 100% khung hình tới sát thanh điều hướng hệ thống.
