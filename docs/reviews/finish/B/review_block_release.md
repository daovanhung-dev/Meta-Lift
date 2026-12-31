# Báo cáo Rà soát các Rào cản Phát hành Production — Meta Lift

| Thuộc tính | Giá trị |
|---|---|
| **Ngày rà soát** | 2026-12-31 10:20 (+07:00) |
| **Nhánh & Commit nguồn** | `develop` · `d0f6f33` (`finish project`, `2026-12-31 10:15:36 +0700`) |
| **Môi trường đối chiếu** | `dev3` (`100.86.86.86`), domain `https://metalift.s2w.click`, Android POCO C40 (`12b304f9`, Android 11) |
| **Nguồn nghiệp vụ & tiêu chuẩn** | [0.bd.md](../../../bd/0.bd.md), [1.QT-KT-01](../../../bd/1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md), [2.BD-02](../../../bd/2.BD-02_Tu-dong-hoa-ho-so-kinh-doanh.md), [repair-and-release.md](../../../../.agents/skills/metalift-production-readiness/references/repair-and-release.md) |
| **Kết luận phát hành** | **`NOT_READY`** |

---

## 1. Tóm tắt điều hành

Meta Lift đã hoàn thành khối lượng lớn luồng nghiệp vụ cốt lõi và đã vượt qua đợt kiểm thử E2E quan trọng `QA-E2E-20261230` (`131/149` ca `PASS` trên nhánh thang kính `GLASS`). Trên commit mới nhất `d0f6f33`, các cổng kiểm tra chất lượng mã nguồn cục bộ đều xanh (`ruff`, `mypy`, `134` backend unit tests, `flutter analyze`, `94` Flutter tests), đồng thời source code đã bổ sung phần lớn các tính năng từng bị đánh dấu `BD_GAP` và `PARTIAL` sau đợt E2E ngày 30/12.

**Tuy nhiên, hệ thống CHƯA đủ điều kiện đi vào trạng thái Production** do đang tồn tại **14 rào cản cụ thể** (gồm **8 rào cản `P0` chặn trực tiếp**, **5 rào cản `P1` rủi ro cao** và **1 rào cản `P2`**), tập trung ở 5 nhóm chính:

| Nhóm rào cản | P0 (Chặn) | P1 (Cao) | P2 (Trung bình) | Trạng thái cổng |
|---|---:|---:|---:|---|
| I. Hạ tầng, mạng & cấu hình triển khai | 3 | 1 | 0 | **BLOCKED (đang lỗi công khai)** |
| II. Kiểm thử hồi quy & bản đóng gói phát hành | 2 | 2 | 0 | **INCOMPLETE** |
| III. Nghiệp vụ, biểu mẫu & phê duyệt chủ dự án | 2 | 0 | 0 | **HUMAN_REQUIRED / BLOCKED** |
| IV. Tích hợp bên ngoài & chốt phạm vi | 0 | 2 | 0 | **HUMAN_REQUIRED / PARTIAL** |
| V. Bảo mật & nhất quán tài liệu | 1 | 0 | 1 | **REVIEW_REQUIRED** |
| **Tổng cộng** | **8** | **5** | **1** | **`NOT_READY`** |

### Bằng chứng đã đạt trên `HEAD d0f6f33` (không thay thế Release Gate)

- **Backend local:** `uv run ruff check .` PASS; `uv run ruff format --check .` PASS (`770` file); `uv run mypy app` PASS (`741` file); `uv run pytest -q` **`134 passed, 4 skipped`** (4 test tích hợp DB bị skip do chưa cấp `METALIFT_QA_DB` / `METALIFT_QA_APP`).
- **Mobile local:** `flutter analyze` PASS (`0` cảnh báo/lỗi); `flutter test` **`94/94 passed`**.
- **Nội bộ `dev3` (qua Tailscale `100.86.86.86`):** `docker` và `nginx` `active` (`nginx -t` OK); `metalift-postgres-1` và `metalift-server-1` `healthy`; `metalift-worker-1` `Up`; checksum `/app/app/api/v1.py` trong container (`a0740444...`) khớp `HEAD d0f6f33`; `http://127.0.0.1:8000/health/ready` trả `HTTP 200`; Worker gọi được Ollama (`http://172.18.0.1:11434/api/tags` → `HTTP 200`); quyền `metalift_app` trên các bảng push/feedback/follow-up/installation templates đều `true`; dung lượng đĩa `/` dùng `33G/54G` (`65%`).

---

## 2. Chi tiết 14 rào cản chặn phát hành Production

### Nhóm I — Hạ tầng, Mạng & Cấu hình triển khai

#### `BLK-01` · `[P0 · INCOMPLETE · Ops/DevOps]` — Endpoint công khai `https://metalift.s2w.click` đang sập do IP động / DNS lệch
- **Hiện trạng & bằng chứng (kiểm tra lúc 10:19 +07:00 ngày 31/12/2026):**
  - Gọi `https://metalift.s2w.click/health/live` và `/health/ready` từ bên ngoài thất bại hoàn toàn (`HTTP 000`, `curl: (60) SSL certificate problem: self-signed certificate in certificate chain`; khi bỏ qua kiểm tra TLS trả `HTTP 404`).
  - DNS phân giải `metalift.s2w.click` sang `42.115.89.188`, trả về chứng chỉ tự ký của một thiết bị đầu ghi camera lạ (`subject=CN=192.168.1.251`, `issuer=Dahua Device XVR CA`), trong khi WAN IP thực tế của `dev3` tại thời điểm kiểm tra là **`1.54.185.62`**.
  - Đây là lần thứ 2 liên tiếp lỗi này xảy ra trong vòng 24 giờ (ngày 30/12 sáng xảy ra sự cố `ENV-002` khi DNS trỏ `113.22.23.0` thuộc dải `FPTDYNAMICIP-NET` trong [PRODUCTION_READINESS_REPORT.md](../../../reports/qa/PRODUCTION_READINESS_REPORT.md)).
- **Tác động:** Toàn bộ ứng dụng Mobile và Web PWA của nhân sự, khách hàng mất kết nối đột ngột hoặc bị chuyển hướng nhầm sang thiết bị lạ trên Internet mỗi khi nhà mạng đổi IP.
- **Điều kiện đóng rào cản:** Chuyển sang hạ tầng có **IP tĩnh** hoặc **Cloudflare Tunnel / reverse proxy ổn định**; xác minh `https://metalift.s2w.click/health/live` và `/health/ready` trả `HTTP 200` với chứng chỉ Let's Encrypt hợp lệ từ nhiều mạng bên ngoài và có cảnh báo uptime tự động.

#### `BLK-02` · `[P0 · INCOMPLETE · Ops/DevOps]` — Cấu hình triển khai trên `dev3` sai chuẩn Production và thiếu Web PWA
- **Hiện trạng & bằng chứng:**
  - Biến môi trường thực tế trong `metalift-server-1` và `metalift-worker-1` đặt `APP_ENV=production` nhưng `MEDIA_PUBLIC_BASE_URL=http://127.0.0.1:8000` (thiếu trong `.env`, rơi về mặc định loopback của [compose.yaml](../../../../compose.yaml)).
  - `CORS_ALLOWED_ORIGINS=[]` và `/etc/nginx/sites-available/metalift` proxy toàn bộ `/` trực tiếp vào `http://127.0.0.1:8000` → `GET https://metalift.s2w.click/` trả **`HTTP 404`**. Bản **Flutter Web PWA** (commit `a2f352c`) chưa được triển khai trên server.
  - Đường dẫn `/home/dev3/deploy/metalift/infra/migrations/20270106_push_app_permissions.sql` trên `dev3` hiện là **thư mục rỗng thuộc quyền `root`** (`drwxr-xr-x`) thay vì file SQL, do lỗi bind-mount của Docker trước khi file tồn tại.
- **Tác động:** Liên kết media sinh từ backend có nguy cơ trỏ `127.0.0.1` không mở được trên máy người dùng; trình duyệt web không truy cập được ứng dụng PWA; tái khởi tạo DB mới từ [compose.yaml](../../../../compose.yaml) sẽ lỗi ở script `015_push_app_permissions.sql`.
- **Điều kiện đóng rào cản:** Cấu hình đúng `MEDIA_PUBLIC_BASE_URL=https://metalift.s2w.click`, thiết lập `CORS_ALLOWED_ORIGINS` theo domain chính thức, triển khai Web PWA qua Nginx đúng cấu hình route SPA + cookie auth, thay thư mục `20270106_push_app_permissions.sql` bằng đúng file SQL nguồn và kiểm thử xác nhận lại trên endpoint thật.

#### `BLK-03` · `[P0 · INCOMPLETE / HUMAN_REQUIRED · Ops + Owner]` — Chưa tách biệt môi trường QA và Production; DB production còn dữ liệu test
- **Hiện trạng & bằng chứng:**
  - `dev3` đang gánh đồng thời 2 vai trò: đặt `APP_ENV=production` + domain công khai, nhưng lại được dùng trực tiếp để chạy E2E (từng bị dịch chuyển đồng hồ hệ thống sang `2027-02-28` để kiểm thử nhắc lịch bảo trì, ảnh hưởng cả timestamp thư mục certbot).
  - Trong cơ sở dữ liệu `metalift` hiện hành trên `dev3` vẫn tồn tại dữ liệu test tổng hợp từ `QA-E2E-20261230` (`10` tài khoản `user_accounts`, `2` `leads`, `1` `projects`, `1` `service_feedback`) trong khi `installation_checklist_templates = 0` và `lead_follow_ups = 0`.
- **Tác động:** Rủi ro lẫn dữ liệu test vào vận hành thật, sai lệch mốc thời gian hệ thống khi test tương lai, và khi dự án thật đi vào lắp đặt sẽ thiếu mẫu checklist lắp đặt ACTIVE.
- **Điều kiện đóng rào cản:** Tách riêng hoàn toàn môi trường `staging/QA` khỏi `production`; làm sạch dữ liệu QA trên DB production, chỉ giữ tài khoản quản trị thật và seed sẵn các mẫu checklist lắp đặt/bảo trì đã được duyệt.

#### `BLK-04` · `[P1 · INCOMPLETE · Ops/DevOps]` — Thiếu nền tảng vận hành Production (Backup tự động, Restore, Monitoring, Rollback, CI/CD)
- **Hiện trạng & bằng chứng (xác nhận từ [BUG_TRACKER.md](../../production-readiness/supervised-mission/BUG_TRACKER.md) và kiểm tra trực tiếp `dev3` ngày 31/12):**
  - **Backup & Restore (`INFRA-BACKUP-001`):** `systemctl list-timers` trên `dev3` không có bất kỳ timer/cron backup tự động nào cho Meta Lift (chỉ có bản dump thủ công trong `/home/dev3/backups/metalift/` từ ngày 25–30/12). Chưa từng diễn tập phục hồi (restore rehearsal) sang môi trường cô lập và chưa chốt RPO/RTO.
  - **Monitoring & Alerting (`INFRA-MONITORING-001`):** Không có công cụ giám sát hạ tầng, lỗi ứng dụng, trạng thái worker/Ollama hay cảnh báo hết dung lượng đĩa (hiện đã dùng `65%` ổ `54G`).
  - **Truy vết triển khai & Migration (`INFRA-DEPLOY-TRACE-001`, `INFRA-MIGRATION-PROVENANCE-001`):** Thư mục `/home/dev3/deploy/metalift` không phải Git checkout, image `metalift-server:latest` không gắn tag/label phiên bản commit cố định để rollback an toàn, và DB chưa có bảng lịch sử migration (`schema_migrations`).
  - **CI/CD:** Repository không có `.github/workflows/` để tự động chặn lỗi lint/test/build trước khi merge.
- **Tác động:** Khi phát sinh sự cố trên production (hỏng dữ liệu, lỗi bản phát hành mới, worker chết ngầm, hết ổ đĩa media), đội vận hành không phát hiện kịp thời và không có quy trình khôi phục đã được chứng minh.
- **Điều kiện đóng rào cản:** Thiết lập backup tự động hằng ngày (DB + media) có lưu ngoài máy chủ và diễn tập restore thành công; cấu hình monitoring/alerting tối thiểu (health, HTTP 5xx, worker heartbeat, disk usage, TLS expiry); áp dụng versioned image tags + migration ledger.

---

### Nhóm II — Kiểm thử hồi quy & Bản đóng gói phát hành

#### `BLK-05` · `[P0 · INCOMPLETE · QA/Dev]` — Chưa chạy lại E2E sau 2 đợt thay đổi mã nguồn rất lớn (`0184bcb` và `d0f6f33`)
- **Hiện trạng & bằng chứng:**
  - Báo cáo E2E đầy đủ nhất là `QA-E2E-20261230` ([walkthrough.md](../A/walkthrough.md), [e2e_testcases.md](../A/e2e_testcases.md), commit `f94ae3c` lúc `2026-12-30 21:45:45 +0700`) với `131/149 PASS` và kết luận **`NOT_READY_FOR_FULL_RELEASE`**.
  - **Sau mốc báo cáo này**, repository đã có 2 thay đổi quy mô toàn hệ thống mà **chưa có bất kỳ lượt E2E thực tế nào được ghi nhận**:
    1. `0184bcb` (`2026-12-30 22:36:14 +0700`, `feat(mobile): adopt Liquid Glass design system`): sửa **90 file mobile** (`+16.526 / -9.273` dòng), thay đổi gần như toàn bộ thành phần giao diện, layout và màn hình các vai trò.
    2. `d0f6f33` (`2026-12-31 10:15:36 +0700`, `finish project`): sửa **588 file**, tái cấu trúc toàn bộ router và module backend sang `backend/app/api/*` và tách `view.py` / `query.py`, kèm chỉnh sửa hàng loạt màn hình mobile.
  - Theo tiêu chuẩn release gate tại [repair-and-release.md](../../../../.agents/skills/metalift-production-readiness/references/repair-and-release.md), không được dùng kết quả kiểm thử của phiên bản cũ để xác nhận cho bản build cuối.
- **Tác động:** Nguy cơ cao tồn tại lỗi hồi quy UI/điều hướng/tương tác cảm ứng sau đại tu Liquid Glass hoặc lỗi định tuyến/serialization ngầm sau đợt tách 588 file mà unit test không phát hiện được.
- **Điều kiện đóng rào cản:** Chạy lại tối thiểu 1 vòng E2E trọn luồng trên bản build cuối `d0f6f33` (hoặc commit mới nhất sau sửa lỗi) trên điện thoại thật + server sạch với 4 vai trò đầy đủ.

#### `BLK-06` · `[P0 · INCOMPLETE · QA/Dev]` — Loạt tính năng vá lỗi sau `QA-E2E-20261230` và 4 DB-gated integration tests chưa được kiểm chứng E2E
- **Hiện trạng & bằng chứng:**
  - Hai commit `f812e7f` và `5f9b8f8` đã bổ sung code để khắc phục phần lớn `BD_GAP` và `PARTIAL` của đợt `QA-E2E-20261230`:
    - `CARE-08` / `CARE-09`: API + UI lịch chăm sóc lại (`lead_follow_ups`) và hàm `publish_follow_ups` trong worker.
    - `CARE-11`: cột `leads.care_status` (`20270110_production_readiness.sql`) và UI cập nhật trạng thái chăm sóc.
    - `SV-21` / `SV-25`: màn hình Admin duyệt ngoại lệ vị trí (`location_reviews_screen.dart`) và yêu cầu đổi lịch (`schedule_changes_screen.dart`).
    - `INS-01` / `INS-10` / `INS-11`: API + UI Admin quản trị/seed/kích hoạt/gán mẫu checklist lắp đặt và hoàn thành mục checklist có ảnh.
    - `MT-17`: API + UI Admin xem chi tiết lịch sử bảo trì (ảnh, chữ ký, nhận xét khách hàng).
    - `X-06`: tự gọi `notifySessionExpired()` trong [service_api.dart](../../../../mobile/lib/core/service_api.dart) khi refresh 401 thất bại.
    - `X-07` & `LEAD-06`: ánh xạ deep-link thông báo trong [notification_routing.dart](../../../../mobile/lib/modules/shared/notifications/notification_routing.dart).
    - `HO-09`: bổ sung ô nhập/sửa SĐT nhân sự trên màn Admin.
    - `CON-04`: phát hiện thiếu từng trường kích thước phương án.
  - Tuy nhiên, tất cả hạng mục trên hiện **mới có unit/widget test** ([test_production_readiness_features.py](../../../../backend/tests/test_production_readiness_features.py), `notification_routing_test.dart`), **chưa có 1 ca kiểm thử E2E thực tế nào** trên `dev3` + thiết bị thật (dữ liệu thực trên `dev3` cho thấy `lead_follow_ups = 0`, `installation_checklist_templates = 0`).
  - Ngoài ra, **4 bài test tích hợp PostgreSQL** (`tests/test_workflow_db.py` [2 ca `GLASS-6`/`MASONRY-4`], `tests/test_push_trigger_db.py`, `tests/test_service_feedback.py`) bị `SKIPPED` trong lần chạy `pytest` trên `HEAD d0f6f33`.
- **Tác động:** Không có bằng chứng thực thi thật rằng các tính năng vừa bổ sung hoạt động trơn tru giữa Mobile, API, Worker và PostgreSQL sau đợt refactor `d0f6f33`.
- **Điều kiện đóng rào cản:** Chạy `pytest` đạt **100% PASS (0 skipped)** trên PostgreSQL QA cô lập gồm đủ 4 ca DB-gated; kiểm thử E2E thực tế trên thiết bị thật từng hạng mục `CARE-08/09/11`, `SV-21/25`, `INS-01/10/11`, `MT-17`, `X-06`, `X-07`, `LEAD-06`, `HO-09`, `CON-04`.

#### `BLK-07` · `[P1 · INCOMPLETE · QA/Dev]` — Còn thiếu độ phủ E2E ở các nhánh nghiệp vụ bắt buộc ngoài đường chính `GLASS`
- **Hiện trạng & bằng chứng (tổng hợp từ [e2e_testcases.md](../A/e2e_testcases.md) và [PRODUCTION_READINESS_REPORT.md](../../../reports/qa/PRODUCTION_READINESS_REPORT.md)):**
  - `QA-E2E-20261230` mới chạy trọn luồng trên 1 công trình **nhà xây mới 4 tầng, thang kính (`GLASS`)**.
  - Các nhánh nghiệp vụ bắt buộc sau **chưa từng được xác minh E2E trên điện thoại thật**:
    - Nhánh **thang hố gạch (`MASONRY`)** (bỏ bước khung/kính, quy tắc dán sill khi ốp gạch vs ốp đá).
    - Nhánh **nhà cải tạo** (KD và KT khảo sát hiện trạng khi không có bản vẽ).
    - Công trình **≥ 7 tầng** có nhiều lượt đo giữa (`L2a`, `L2b`, ...).
    - Nhánh **Import Excel danh sách Lead hàng loạt** và chống trùng (`A01–A10`).
    - Nhánh **kiểm định không đạt / kiểm định lại** và **PIT không đạt cần khắc phục**.
    - Hai ca `NOT_RUN` trong bảng 149 ca: `MT-03` (chặn VT chuyển bảo trì khi chưa thu đủ 10%) và `AI-04` (cảnh báo Admin khi lịch bảo trì quá hạn).
- **Tác động:** Các nhánh rẽ đặc thù trong thực tế công trường (chiếm tỷ lệ lớn như thang hố gạch, nhà cải tạo, import Excel hàng loạt) có thể phát sinh lỗi chặn nghiệp vụ ngay khi vận hành thật.
- **Điều kiện đóng rào cản:** Thực thi E2E ít nhất 1 dự án phụ nhánh **MASONRY / nhà cải tạo** và kiểm thử các nhánh `A01–A10`, `MT-03`, `AI-04`, nhánh kiểm định lại.

#### `BLK-08` · `[P1 · INCOMPLETE · Mobile/Web QA]` — Bản build phát hành Android Release & Web PWA chưa khớp `HEAD` và chưa kiểm thử đóng gói
- **Hiện trạng & bằng chứng:**
  - File `mobile/build/app/outputs/flutter-apk/app-release.apk` hiện có timestamp `2026-12-30 21:34` — **cũ hơn 2 commit `0184bcb` và `d0f6f33`**.
  - Trên thiết bị thật POCO C40 (`12b304f9`), chỉ mới cài gói debug QA `com.metalift.metalift_mobile.qa` (`lastUpdateTime=2026-12-31 10:10:46`); gói phát hành `com.metalift.metalift_mobile` ký bằng release keystore chưa được build lại từ `d0f6f33` và chưa kiểm thử cài đặt/chạy thực tế.
  - Bản `mobile/build/web/` vừa build cục bộ lúc `2026-12-31 10:14`, chưa được triển khai lên server và chưa kiểm thử giao diện (desktop + mobile viewport, console/network errors, luồng cookie auth) trên Firefox có giao diện theo [project-workflow.md](../../../../.agents/workflows/project-workflow.md) §6.
- **Tác động:** Không bảo đảm bản APK release (minify/signing/env) và Web PWA hoạt động giống bản debug; nguy cơ lỗi chữ ký, cấu hình URL hoặc lỗi hiển thị trình duyệt khi bàn giao.
- **Điều kiện đóng rào cản:** Build mới `app-release.apk` (và AAB nếu phát hành Play Store) từ đúng commit chốt release, xác minh chữ ký v2/v3 và cài kiểm thử smoke trên thiết bị thật; triển khai Web PWA và kiểm thử đầy đủ bằng Firefox trên cả kích thước desktop và mobile.

---

### Nhóm III — Nghiệp vụ, Biểu mẫu & Phê duyệt chủ dự án

#### `BLK-09` · `[P0 · HUMAN_REQUIRED · Product/Khách hàng + Dev]` — Thiếu bảng giá, thông tin pháp nhân và bộ biểu mẫu thương mại chính thức (BD-02)
- **Hiện trạng & bằng chứng (từ [2.BD-02](../../../bd/2.BD-02_Tu-dong-hoa-ho-so-kinh-doanh.md) §10 và [PLAN_LUNA_BD02_Ho_so_thuong_mai.md](../../../plans/PLAN_LUNA_BD02_Ho_so_thuong_mai.md)):**
  - Khách hàng chưa cung cấp 6 nhóm đầu vào bắt buộc: (1) bảng giá thực tế và công thức vượt cấu hình cơ sở, (2) mẫu chính thức cho báo giá (`BG-01`), hợp đồng (`HD-01`), phụ lục (`PL-01`), đề nghị thanh toán (`DNTT-01`), xác nhận nhận tiền (`XNTT-01`), (3) mẫu bản vẽ chuẩn theo từng loại thang, (4) thuế suất & điều kiện thương mại/bảo hành, (5) thông tin pháp nhân/MST/tài khoản ngân hàng thật, (6) quy ước đánh số hồ sơ.
  - Mọi chứng từ Word/PDF sinh ra hiện vẫn là mẫu đề xuất mang nhãn **"DỰ THẢO — CHỜ XÁC NHẬN"**.
  - Pha **L4** (quy trình đo thực tế từng thang, tạo bản vẽ sửa đổi và Trưởng phòng Kỹ thuật duyệt bản vẽ chính thức) được chính tài liệu [2.BD-02](../../../bd/2.BD-02_Tu-dong-hoa-ho-so-kinh-doanh.md) ghi nhận chưa hoàn thiện.
- **Tác động:** Không thể phát hành báo giá, hợp đồng và phiếu thu có giá trị pháp lý/thương mại cho khách hàng thật.
- **Điều kiện đóng rào cản:** Khách hàng cung cấp và ký duyệt bộ mẫu thật + bảng giá thật → cập nhật renderer và đối chiếu 1-1 trên file xuất ra (hoặc ký văn bản chấp nhận phát hành nội bộ giai đoạn 1 với phạm vi bỏ qua phát hành chứng từ chính thức ra khách hàng).

#### `BLK-10` · `[P0 · HUMAN_REQUIRED · Product/Chủ dự án]` — Đặc tả nghiệp vụ `QT-KT-01` và bộ tài liệu thiết kế V1.2 chưa được phê duyệt
- **Hiện trạng & bằng chứng (từ [1.QT-KT-01](../../../bd/1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md), [ReadinessMatrix.md](../../../governance/ReadinessMatrix.md), [OpenIssues.md](../../../governance/OpenIssues.md), [RenderReview.md](../../../verification/RenderReview.md)):**
  - [1.QT-KT-01](../../../bd/1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md) vẫn là **bản dự thảo lần 2 ngày 26/12/2026**, chưa có chữ ký duyệt của Giám đốc; phần **10 hạng mục checklist của `BM-11` để trống** trong tài liệu gốc.
  - Bộ tài liệu thiết kế V1.2 đang ở trạng thái **`BLOCKED / REVIEW_REQUIRED`**:
    - Còn **12 Open Issue mức `P0` đang `OPEN`** (đáng chú ý: `OI-QA-001` thiếu hồ sơ Q01–Q13 gốc; `OI-M01/M02` mô hình hợp đồng–dự án–thang; `OI-Q02/Q13` phân quyền chi tiết, phạm vi dữ liệu, bảo mật & lưu trữ; `OI-Q03/Q12` tiêu chí chấm điểm và phạm vi hành động AI; `OI-Q07/Q08` quy tắc nhắc lịch/múi giờ/ngưỡng GPS; `OI-Q10/Q11` tiêu chuẩn nghiệm thu kỹ thuật & chu kỳ bảo hành/bảo trì).
    - **0/46 trang sơ đồ Draw.io** được nghiệm thu trực quan (`OI-DOC-004`).
- **Tác động:** Quy tắc tính ngưỡng GPS (`50m`), tiêu chí chấm điểm AI, danh mục kiểm tra bảo trì BM-11, chính sách lưu trữ dữ liệu và phân quyền chi tiết chưa có căn cứ phê duyệt chính thức, dễ gây tranh chấp vận hành khi áp dụng thực tế.
- **Điều kiện đóng rào cản:** Chủ dự án phê duyệt chính thức `QT-KT-01` (điền đủ danh mục `BM-11` chuẩn theo loại thang) và ký biên bản chốt các quy tắc P0 (chấp nhận hành vi hiện tại của hệ thống hoặc yêu cầu chỉnh sửa cụ thể trước go-live).

---

### Nhóm IV — Tích hợp bên ngoài & Xác nhận phạm vi

#### `BLK-11` · `[P1 · INCOMPLETE / HUMAN_REQUIRED · Mobile/Ops/Owner]` — Thông báo nền Android chưa dùng FCM và chưa nghiệm thu độ tin cậy nền
- **Hiện trạng & bằng chứng:**
  - `FCM_SERVICE_ACCOUNT_JSON` đang để trống trên `dev3`. Theo chỉ thị không dùng Firebase ở giai đoạn QA, ứng dụng Android hiện dùng cơ chế tự hỏi server trong [android_push_notifications.dart](../../../../mobile/lib/services/push/android_push_notifications.dart): **3 giây/lần khi mở app (foreground)** và **WorkManager định kỳ tối thiểu 15 phút/lần ở nền (background)**.
  - Trong các báo cáo QA ([PRODUCTION_READINESS_REPORT.md](../../../reports/qa/PRODUCTION_READINESS_REPORT.md) mục `FCM-001`, [walkthrough.md](../A/walkthrough.md) mục `X-07`), độ trễ thông báo khi máy tắt màn hình lâu / Android Doze Mode / khởi động lại máy / phục hồi sau mất mạng **chưa được kiểm chứng đầy đủ**.
- **Tác động:** Nhân sự Sale và Kỹ thuật có thể nhận trễ thông báo quan trọng (nhắc lịch chăm sóc lại, nhắc khảo sát/bảo trì, phân công gấp, chỉ thị AI) từ 15 phút trở lên hoặc bị hệ điều hành Android OEM (Xiaomi/MIUI, Samsung, OPPO) chặn chạy nền.
- **Điều kiện đóng rào cản:** Kiểm thử thực tế độ trễ và độ tin cậy trên thiết bị Android thật khi khóa màn hình / Doze / bị kill app; chủ dự án ký xác nhận chấp nhận độ trễ poll nền ≥15 phút hoặc cấp cấu hình Firebase/FCM riêng cho Production để bật push tức thời.

#### `BLK-12` · `[P1 · HUMAN_REQUIRED / OUT_OF_SCOPE · Product/Owner]` — Chưa có SMS OTP thật và VoIP / ghi âm cuộc gọi trong app (`HO-10`)
- **Hiện trạng & bằng chứng:**
  - **SMS OTP ([list_feature.md](../../../list_feature.md) mục 3):** Chưa tích hợp SMS gateway cho luồng khách hàng tự đăng ký/xác minh số điện thoại; hiện dựa vào luồng Sale tạo tài khoản chủ nhà và khách đổi mật khẩu lần đầu.
  - **Gọi điện & ghi âm (`HO-10`, [voice_call/screen.dart](../../../../mobile/lib/modules/shared/voice_call/screen.dart)):** Màn hình gọi điện chỉ chuyển sang ứng dụng gọi mặc định của thiết bị (`tel:`), không có VoIP và không tự ghi âm cuộc gọi trong app. Theo [SKILL.md](../../../../.agents/skills/metalift-production-readiness/SKILL.md) §4, tích hợp tổng đài riêng tạm nằm ngoài phạm vi đợt kiểm thử, nhưng BD gốc ([0.bd.md](../../../bd/0.bd.md) mục B.1 & C.5) có đề cập gọi/ghi âm và giám sát cuộc gọi Sale.
- **Tác động:** Nếu lãnh đạo kỳ vọng hệ thống tự động giám sát/ghi âm cuộc gọi Sale hoặc tự gửi OTP cho khách hàng ngay ngày Go-Live thì sản phẩm chưa đáp ứng.
- **Điều kiện đóng rào cản:** Lập biên bản chốt phạm vi phiên bản v1 (chính thức chấp nhận ngoại lệ không có VoIP/ghi âm và không có SMS OTP tự đăng ký, dùng chat + ghi chú cuộc gọi thủ công), hoặc bổ sung tích hợp nhà cung cấp trước khi phát hành.

---

### Nhóm V — Bảo mật & Nhất quán tài liệu

#### `BLK-13` · `[P0 · HUMAN_REQUIRED · Security/Owner]` — Chưa đóng sự cố lộ mật khẩu SSH `dev3` và chưa xoay vòng bộ secret Production
- **Hiện trạng & bằng chứng (từ [BUG_TRACKER.md](../../production-readiness/supervised-mission/BUG_TRACKER.md) mục `SECURITY-SESSION006-SSH-OUTPUT` và [PROJECT_OWNER_ACTION_REQUIRED.md](../../production-readiness/supervised-mission/PROJECT_OWNER_ACTION_REQUIRED.md)):**
  - Phiên `Session 006` ngày 29/12 đã ghi nhận sự cố mật khẩu SSH `dev3` bị in ra tool output của cuộc hội thoại; chưa có biên bản xác nhận đã xoay vòng (rotate) mật khẩu hoặc quyết định đóng sự cố của chủ dự án (`SEC-001` / `SECURITY-SESSION006-SSH-OUTPUT`).
  - Mật khẩu khởi tạo mặc định cho tài khoản khách hàng đang cố định trong [config.py](../../../../backend/app/core/config.py#L51) (`customer_initial_password = "1234567890"`).
- **Tác động:** Rủi ro lộ quyền truy cập hạ tầng hoặc truy cập trái phép tài khoản khách hàng mới tạo nếu mật khẩu mặc định bị đoán trước khi khách kịp đổi.
- **Điều kiện đóng rào cản:** Thực hiện xoay vòng toàn bộ mật khẩu SSH/sudo, khóa truy cập SSH bằng SSH key (tắt password auth nếu phù hợp), xoay vòng toàn bộ secret trong `.env` production (`POSTGRES_PASSWORD`, `METALIFT_DB_PASSWORD`, `JWT_SECRET_KEY`, `REFRESH_TOKEN_PEPPER`), và xem xét sinh mật khẩu khởi tạo ngẫu nhiên một lần cho khách hàng.

#### `BLK-14` · `[P2 · INCOMPLETE · Docs]` — Đường dẫn `docs/bd/bd.md` bị đứt sau khi tổ chức lại thư mục `docs/bd/`
- **Hiện trạng & bằng chứng:**
  - Commit `de4a942` đổi tên `docs/bd/bd.md` thành [0.bd.md](../../../bd/0.bd.md) nhưng các tài liệu điều hướng chính gồm [AGENTS.md](../../../../AGENTS.md), [project-workflow.md](../../../../.agents/workflows/project-workflow.md), [INDEX.md](../../../INDEX.md), [AgentReference.md](../../../AgentReference.md) và [docs/README.md](../../../README.md) vẫn trỏ về `docs/bd/bd.md` (không còn tồn tại).
- **Tác động:** Không chặn runtime sản phẩm, nhưng làm hỏng liên kết kiểm định tài liệu và gây lỗi nạp context tự động cho quy trình bảo trì sau này.
- **Điều kiện đóng rào cản:** Cập nhật đồng bộ toàn bộ liên kết nội bộ sang `docs/bd/0.bd.md`, `1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md`, `2.BD-02_Tu-dong-hoa-ho-so-kinh-doanh.md` và chạy lại validator liên kết.

---

## 3. Lịch sử đối chiếu các đợt kiểm thử (25/12 – 31/12/2026)

| Ngày | Báo cáo / Mốc nguồn | Kết quả chính | Lý do chưa thể kết luận Production Ready |
|---|---|---|---|
| 25/12 | [list_feature.md](../../../list_feature.md), [check_screen.md](../../check_screen.md) | Demo cơ bản 4 vai trò | Thiếu nhiều API khảo sát/bảo trì/AI/chat; lệch thiết kế Stitch. |
| 26/12 | [QT-KT-01_tinh-trang-chuc-nang_20261226.md](../../QT-KT-01_tinh-trang-chuc-nang_20261226.md), [QAReport.md](../../../verification/QAReport.md) | Hoàn tất logic 16 bước QT-KT-01; kiểm cấu trúc tài liệu PASS | Chưa chạy E2E thật; 12 Open Issue P0; 0/46 visual review Draw.io. |
| 27/12 | [MetaLift_BD_TestReport_20261227.md](../../MetaLift_BD_TestReport_20261227.md) | Quality gate local PASS | Chặn tại `QA-001` (app role thiếu quyền `push_devices`). |
| 28–29/12 | [QA-20261228-232823](../../production-readiness/QA-20261228-232823/PRODUCTION_READINESS_REPORT.md), [PRODUCTION_STATUS.md](../../production-readiness/supervised-mission/PRODUCTION_STATUS.md) | Khắc phục `QA-001`, Ollama local, clock skew, AI tiếng Việt, BM-10 UI | Thiếu E2E trọn luồng, thiếu backup/monitoring, phát sinh sự cố lộ credential `Session 006`. |
| 30/12 sáng | [PRODUCTION_READINESS_REPORT.md](../../../reports/qa/PRODUCTION_READINESS_REPORT.md) (`QA-20261230-0034`) | `33 PASS / 13 PARTIAL / 480 NOT_TESTED` (trên 526 ca) | Gián đoạn nặng do `dev3` sập kết nối (`ENV-002`, DNS động). |
| 30/12 tối | [walkthrough.md](../A/walkthrough.md), [e2e_testcases.md](../A/e2e_testcases.md) (`QA-E2E-20261230`) | **`131 PASS (87.9%)`, `7 PARTIAL`, `9 BD_GAP`, `0 FAIL`, `2 NOT_RUN`** | Còn 9 `BD_GAP`, 7 `PARTIAL`, mới test nhánh `GLASS`, thiếu mẫu thật BD-02. |
| 30/12 21:45 → 31/12 10:15 | `f812e7f`, `5f9b8f8`, `0184bcb`, `d0f6f33` | Đã code vá phần lớn gap, đại tu UI Liquid Glass (`90` file), tái cấu trúc backend/mobile (`588` file); unit/widget tests xanh (`134` BE + `94` Mobile) | **Chưa chạy lại E2E sau `0184bcb` + `d0f6f33`**, `app-release.apk` cũ, Web PWA chưa deploy, và `https://metalift.s2w.click` đang sập DNS (`BLK-01`). |

---

## 4. Lộ trình gỡ rào cản bắt buộc trước khi Go-Live

### Bước 1 — Khóa hạ tầng & bảo mật (bắt buộc làm trước)
1. Xử lý `BLK-01`: chuyển `metalift.s2w.click` sang IP tĩnh hoặc Cloudflare Tunnel ổn định, khôi phục `HTTP 200` + TLS Let's Encrypt hợp lệ từ Internet.
2. Xử lý `BLK-02` & `BLK-03`: tách môi trường Production sạch khỏi QA; đặt `MEDIA_PUBLIC_BASE_URL=https://metalift.s2w.click`, cấu hình `CORS_ALLOWED_ORIGINS`, deploy Flutter Web PWA trên Nginx, sửa mount file `20270106_push_app_permissions.sql`, dọn dữ liệu QA và seed mẫu checklist lắp đặt/bảo trì ACTIVE.
3. Xử lý `BLK-13`: xoay vòng toàn bộ mật khẩu SSH/sudo và secret `.env` production; đánh giá sinh mật khẩu khởi tạo ngẫu nhiên cho khách hàng.
4. Xử lý `BLK-04`: bật backup tự động hằng ngày (DB + media) + diễn tập restore thành công; dựng giám sát uptime/lỗi/disk và quy ước tag image + bảng migration ledger.

### Bước 2 — Chạy hồi quy E2E & đóng gói trên bản cuối
5. Xử lý `BLK-06` & `BLK-08`: chạy `pytest` đạt **0 skipped** (gồm đủ 4 test DB-gated); build lại `app-release.apk` từ commit chốt release và cài kiểm thử trên thiết bị thật; kiểm thử Web PWA bằng Firefox (desktop + mobile viewport).
6. Xử lý `BLK-05` & `BLK-07`: chạy trọn bộ E2E hồi quy trên bản cuối (sau Liquid Glass & refactor) gồm **1 dự án `GLASS`** + **1 dự án `MASONRY` / nhà cải tạo**, xác minh thực tế toàn bộ tính năng mới (`CARE-08/09/11`, `SV-21/25`, `INS-01/10/11`, `MT-17`, `X-06/X-07`, `LEAD-06`, `HO-09`, `A01–A10`, `MT-03`, `AI-04`).
7. Xử lý `BLK-14`: cập nhật các đường dẫn `docs/bd/bd.md` cũ sang `docs/bd/0.bd.md`.

### Bước 3 — Phê duyệt nghiệp vụ & ký chốt phạm vi phát hành
8. Xử lý `BLK-09`, `BLK-10`, `BLK-11`, `BLK-12`:
   - Nhận bộ biểu mẫu thương mại & bảng giá chính thức từ khách hàng để gỡ nhãn **"DỰ THẢO"** (hoặc ký chấp nhận phát hành nội bộ giai đoạn 1).
   - Ký duyệt chính thức `QT-KT-01` (chốt 10 hạng mục `BM-11`) và đóng 12 Open Issues P0 (hoặc phê duyệt danh sách ngoại lệ cho bản v1).
   - Chốt chính thức phạm vi v1 cho thông báo nền (poll 15 phút vs FCM), SMS OTP và VoIP/ghi âm cuộc gọi (`HO-10`).

Chỉ chuyển trạng thái sang **`PRODUCTION_READY`** khi toàn bộ rào cản **`P0`** (`BLK-01`, `BLK-02`, `BLK-03`, `BLK-05`, `BLK-06`, `BLK-09`, `BLK-10`, `BLK-13`) được đóng bằng bằng chứng xác minh thực tế trên bản phát hành cuối, và các mục **`P1`** có phương án hoàn tất hoặc ngoại lệ được chủ dự án phê duyệt bằng văn bản.
