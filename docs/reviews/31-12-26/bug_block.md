# Báo cáo Tổng hợp Các Phần Chưa Hoàn Thiện, Lỗi & Rào Cản — Meta Lift

| Thuộc tính | Giá trị |
|---|---|
| **Ngày rà soát** | 2026-12-31 15:15 (+07:00) |
| **Nhánh & trạng thái Git** | `develop` (trên nền `HEAD d0f6f33` + thay đổi local chưa commit) |
| **Môi trường đối chiếu trực tiếp** | `dev3` (`100.86.86.86`), `https://metalift.s2w.click`, Android POCO C40 (`12b304f9`, Android 11) |
| **Nguồn rà soát** | Toàn bộ source `backend/`, `mobile/`, `infra/`, `deploy/`, `tools/metalift_docs/`; `docs/bd/*`; `docs/governance/*`; `docs/verification/*`; `docs/reviews/*` (gồm `finish/A`, `finish/B`, `production-readiness/*`); `docs/notes/*` |
| **Kết luận hiện tại** | **`NOT_READY`** (chưa đủ điều kiện bàn giao Production hoàn chỉnh) |

---

## 1. Tóm tắt điều hành

Tính đến **15:15 ngày 31/12/2026**, phần lớn lỗi chặn hạ tầng và phê duyệt nghiệp vụ từng nêu tại [review_block_release.md](../finish/B/review_block_release.md) (10:20 sáng 31/12) **đã được giải quyết**, cụ thể:
- **Đã xử lý:** Endpoint công khai `https://metalift.s2w.click/` và `/health/live`, `/health/ready` đang trả `HTTP 200` (TLS hợp lệ); đã đặt `MEDIA_PUBLIC_BASE_URL=https://metalift.s2w.click` và `CORS_ALLOWED_ORIGINS=["https://metalift.s2w.click"]`; đã có bảng `metalift.schema_migrations` và sửa file `20270106_push_app_permissions.sql`; đã seed `2` mẫu lắp đặt `ACTIVE` (`GLASS`/`MASONRY`) và hồ sơ pháp nhân; đã ghi nhận quyết định phê duyệt `DEC-010` → `DEC-019` trong [DecisionLog.md](../../governance/DecisionLog.md); đã bổ sung luồng khách hàng tự đăng ký (`DEC-014`), Trợ lý AI Admin chỉ đọc, sửa lỗi API 404/409 (`responses.py`, `api_sl27`, `api_gu12`), đại tu giao diện Apple Liquid Glass và đặt mặc định chế độ **Sáng** + chuyển nhanh Sáng/Tối.
- **Kiểm tra tự động hiện tại:** Backend `uv run pytest -q` đạt **`144 passed, 6 skipped`**; Mobile `flutter analyze --no-pub` đạt **`0` lỗi**, `flutter test` đạt **`105/105 passed`**.

**Tuy nhiên, rà soát toàn bộ mã nguồn, môi trường `dev3`, thiết bị thật và hệ thống tài liệu cho thấy dự án vẫn còn `17` hạng mục chưa hoàn thiện / lỗi / rào cản** (`7` mức `P0`, `7` mức `P1`, `3` mức `P2`) và **`4` hạng mục đã chốt hoãn sang sau v1 (`OUT_OF_SCOPE / DEFERRED`)**:

| Nhóm | P0 (Chặn) | P1 (Cao) | P2 (Nhẹ) | Trạng thái |
|---|---:|---:|---:|---|
| I. Đóng gói phát hành, đồng bộ server & Git | 4 | 0 | 0 | **BLOCKED / INCOMPLETE** |
| II. Chất lượng AI & lỗi nhỏ Backend | 1 | 0 | 1 | **HUMAN_REQUIRED / INCOMPLETE** |
| III. Kiểm thử E2E & hồi quy trên bản cuối | 2 | 2 | 0 | **INCOMPLETE** |
| IV. Hoàn thiện UI/UX Mobile còn tồn đọng | 0 | 1 | 1 | **INCOMPLETE** |
| V. Chứng từ thương mại & cấu hình Production thực tế | 1 | 2 | 0 | **HUMAN_REQUIRED** |
| VI. Lỗi kiểm định & mâu thuẫn tài liệu | 0 | 2 | 1 | **INCOMPLETE** |
| **Tổng cộng** | **8** *(7 kỹ thuật/vận hành + 1 hồ sơ thương mại)* | **7** | **3** | **`NOT_READY`** |

---

## 2. Chi tiết các phần chưa hoàn thiện & rào cản phát hành

### Nhóm I — Đóng gói phát hành, Đồng bộ Server & Quản trị mã nguồn

#### `GAP-01` · `[P0 · INCOMPLETE · Dev/Ops]` — Thay đổi lớn trong working tree chưa commit & Web PWA trên `dev3` đã cũ
- **Bằng chứng thực tế:**
  - `git status --short --branch` đang có **hơn 100 tệp đã sửa/mới chưa được commit** trên nhánh `develop` sau `HEAD d0f6f33` (gồm toàn bộ đại tu UI/UX Liquid Glass, chế độ Sáng/Tối mặc định Sáng, luồng khách tự đăng ký, Trợ lý AI Admin, sửa `responses.py`/`api_sl27`/`api_gu12`, migrations `20270111`/`20270112`, tài liệu `forms.md`/`DecisionLog.md`).
  - Thư mục Web PWA đang phục vụ trên `dev3` (`/var/www/metalift-web`, timestamp `Dec 31 03:14 UTC` = `10:14 ICT`) và bản build cục bộ `mobile/build/web/` (`11:38 ICT`) đều **cũ hơn toàn bộ bản nâng cấp UI/UX và chế độ mặc định Sáng (`15:02 ICT`)**.
  - Chưa triển khai lại bản Web PWA mới và chưa kiểm thử lại bằng **Firefox có giao diện** trên cả kích thước desktop và mobile theo `.agents/workflows/project-workflow.md`.
- **Cần làm để đóng:** Rà soát diff sạch, commit có tổ chức theo nhánh; build lại `flutter build web --release`, đồng bộ lên `/var/www/metalift-web` (hoặc server Production) và kiểm thử thực tế trên Firefox.

#### `GAP-02` · `[P0 · INCOMPLETE · Mobile]` — Bản đóng gói Android Release (`APK` & `AAB`) đã cũ so với source hiện tại
- **Bằng chứng thực tế:**
  - `mobile/build/app/outputs/flutter-apk/app-release.apk` (`69,3 MB`) và `mobile/build/app/outputs/bundle/release/app-release.aab` (`66,5 MB`) đều có timestamp **`12:51 ngày 31/12`** — cũ hơn bản sửa nhãn/icon KPI, sửa API, và chế độ mặc định **Sáng** + nút chuyển nhanh Sáng/Tối (`15:02`).
  - Trên điện thoại thật POCO C40 (`12b304f9`), chỉ mới cài và test gói **debug QA** (`com.metalift.metalift_mobile.qa`); bản **release** (`com.metalift.metalift_mobile`, ký bằng keystore release) từ mã nguồn mới nhất chưa được build lại và smoke-test trực tiếp.
- **Cần làm để đóng:** Build lại `app-release.apk` và `app-release.aab` (`1.0.0+10`) từ commit chốt cuối cùng, xác minh chữ ký và cài kiểm thử trực tiếp trên máy Android thật.

#### `GAP-03` · `[P0 · HUMAN_REQUIRED · iOS/macOS]` — Bản phát hành iOS App Store (`1.0.0+10`) chưa biên dịch `.ipa` và chưa kiểm thử trên iPhone thật
- **Bằng chứng thực tế:**
  - Theo quyết định `DEC-018` (`SCP-04 = C` trong [forms.md](../finish/B/forms.md)), v1 phân phối trên **cả Android và iOS App Store** ở phiên bản `1.0.0+10`.
  - Theo [deploy/ios/README.md](../../../deploy/ios/README.md), máy phát triển chạy Linux nên hiện mới dừng ở bước chuẩn bị cấu hình `Info.plist`; chưa chạy `pod install`, chưa biên dịch `flutter build ipa --release`, chưa ký Apple Developer Distribution Certificate/Provisioning Profile và chưa kiểm thử trên iPhone thật (Camera, Ảnh, GPS `WhenInUse`, chế độ Sáng/Tối, Safari/WebView).
- **Cần làm để đóng:** Chủ dự án / kỹ sư macOS build `.ipa` trên macOS + Xcode, ký số, đẩy TestFlight và xác minh thực tế trên iPhone thật.

#### `GAP-04` · `[P0 · INCOMPLETE · Ops/DB]` — Cơ sở dữ liệu `dev3` vẫn còn dữ liệu QA, chưa dọn sạch theo `DEC-019`
- **Bằng chứng thực tế (truy vấn trực tiếp PostgreSQL trên `dev3` lúc 15:11):**
  - `user_accounts = 9` (trong đó **`8` tài khoản là dữ liệu QA**: `qa_uiux_*` và tài khoản khách tự tạo `ml3010876f54ad47fe9033ed1bb04d2190`).
  - `leads = 3`, `projects = 1` đều là dữ liệu kiểm thử tổng hợp.
  - Theo `DEC-019` (`INF-06/07/08`), sau khi hoàn tất E2E phải dọn sạch toàn bộ dữ liệu test, chỉ giữ duy nhất 1 tài khoản `admin` (`Admin`, scope `GLOBAL`) cùng 3 danh mục chuẩn đã duyệt (hồ sơ pháp nhân, mẫu lắp đặt `QT-KT-01-V1`, mẫu bảo trì `BM-11`).
  - Ngoài ra vẫn còn file tạm kiểm thử ngoài repo tại `/tmp/metalift-pr-chk/` và file mẫu `/sdcard/Download/qa_leads_*.xlsx` trên điện thoại test.
- **Cần làm để đóng:** Sau khi kết thúc toàn bộ vòng E2E cuối cùng, khôi phục/làm sạch DB `dev3` theo đúng `DEC-019` (đã có bản backup trước kiểm thử tại `/home/dev3/backups/metalift/before-uiux-audit-20261231.dump`) và dọn file tạm.

---

### Nhóm II — Chất lượng AI & Lỗi nhỏ Backend

#### `GAP-05` · `[P0 · HUMAN_REQUIRED / Infra · AI]` — Mô hình AI Ollama hiện tại trên `dev3` (`qwen2.5:1.5b`) không đạt chất lượng phân tích hội thoại Sale tiếng Việt
- **Bằng chứng thực tế (chạy worker & benchmark trực tiếp trên `dev3` lúc 13:51):**
  - `metalift-worker-1` đang cấu hình `OLLAMA_MODEL=qwen2.5:1.5b` (chạy trên CPU).
  - Trên hội thoại chăm sóc tiếng Việt rõ ràng và tích cực của `Sale A`, lượt chạy thực tế mất **~29,2 giây/lượt** và trả kết quả kém chất lượng:
    - `potential: "UNKNOWN"`, `sentiment: "NEUTRAL"`.
    - `advice` trả về **tiếng Trung** (`"请提供具体楼层信息和预约时间。"`), khiến `_advice_for_sale` phải thay bằng câu hướng dẫn fallback chung chung.
    - Mảng `evidence` chỉ trả **2/10 phần tử** thay vì đủ 10 tiêu chí `C01..C10` trích dẫn nguyên văn → `_build_criteria` chấm **`0/100` điểm** cho hầu hết trường hợp thật và liên tục sinh yêu cầu chỉ thị `instruction-request` giả.
  - Benchmark thử mô hình lớn hơn có sẵn trên máy là `qwen3.5:2b-q4_K_M` bị **timeout > 45 giây** trên CPU của `dev3` (vượt xa ngưỡng 12s của `chat_reply`).
- **Tác động:** Tính năng lõi của BD (AI chấm điểm chăm sóc Sale theo 10 tiêu chí và phân loại tiềm năng khách hàng `HOT/WARM/COOL/COLD`) gần như luôn rơi về trạng thái fallback `0 điểm / UNKNOWN` trên môi trường CPU hiện tại.
- **Cần làm để đóng:** Nâng cấp hạ tầng chạy AI (máy có GPU hoặc CPU đủ mạnh để chạy mô hình tiếng Việt ≥ 7B) hoặc cấu hình endpoint LLM tiếng Việt đạt chuẩn cho Production; giữ nguyên quy tắc chống bịa trích dẫn trong `worker.py` và chạy lại benchmark xác minh độ chính xác trên bộ câu hội thoại tiếng Việt thật.

#### `GAP-06` · `[P2 · INCOMPLETE · Backend]` — Một số chi tiết mã nguồn Backend nhỏ cần dọn nốt
- **Bằng chứng thực tế:**
  1. [backend/app/modules/guest/api_gu12_submit_visit_feedback/view.py](../../../backend/app/modules/guest/api_gu12_submit_visit_feedback/view.py): khi `visit is None`, đã trả `404` kèm `business_code = ML-RESOURCE-001`, nhưng chưa truyền `message` nên vẫn rơi về chuỗi chung `"Hệ thống chưa thể xử lý yêu cầu."` (đã xác minh live trên `dev3`).
  2. [backend/app/modules/commercial/models.py](../../../backend/app/modules/commercial/models.py) và [api_cm05_update_commercial_profile/query.py](../../../backend/app/modules/commercial/api_cm05_update_commercial_profile/query.py): dù đã ép rỗng `''` khi cập nhật DB, schema Pydantic và câu SQL vẫn còn khai báo các trường `bankName`, `bankAccountName`, `bankAccountNumber` — nên rà soát dọn sạch nếu không còn cần tương thích ngược theo `DEC-016` (`COM-05`/`COM-07`).

---

### Nhóm III — Kiểm thử E2E & Hồi quy còn thiếu trên bản cuối

#### `GAP-07` · `[P0 · INCOMPLETE · QA/Backend]` — `6` bài kiểm thử tích hợp PostgreSQL đang bị `SKIPPED`
- **Bằng chứng thực tế (`uv run pytest -rs` lúc 15:12):**
  - Tổng kết: **`144 passed, 6 skipped`** — 6 ca tích hợp DB thật không được chạy do thiếu biến môi trường PostgreSQL QA cô lập (`DATABASE_URL` / `metalift_app`):
    - `tests/test_admin_ai_chat.py:90` (1 ca)
    - `tests/test_push_trigger_db.py:15` (1 ca)
    - `tests/test_release_readiness_blockers.py:139` (1 ca)
    - `tests/test_service_feedback.py:36` (1 ca)
    - `tests/test_workflow_db.py:26` (2 ca: `GLASS-6` và `MASONRY-4` kèm reminder outbox)
- **Cần làm để đóng:** Chạy toàn bộ `pytest` trên PostgreSQL QA cô lập đạt **100% PASS (`0 skipped`)** sau commit cuối.

#### `GAP-08` · `[P0 · INCOMPLETE · QA/E2E]` — Chưa chạy trọn luồng E2E mới từ đầu đến cuối trên bản build cuối cùng
- **Bằng chứng thực tế (đối chiếu [e2e_testcases.md](../finish/A/e2e_testcases.md) và đợt kiểm thử ngày 31/12):**
  - Đợt E2E đầy đủ gần nhất (`QA-E2E-20261230`, `131/149 PASS`) chạy trên commit cũ `f94ae3c` (**trước** đại tu Liquid Glass, **trước** refactor `588` file `d0f6f33`, **trước** UI/UX Audit và chế độ Sáng/Tối mặc định Sáng).
  - Trong đợt kiểm thử ngày 31/12 trên POCO C40, đã xác minh tốt auth/RBAC/cô lập dữ liệu chéo, Lead → Contract → Signing → Owner/Address → Handover → Assign Tech → Survey/PIT/GPS/Condition/Feedback và màn hình populated của Admin/Sale/Kỹ thuật, **nhưng chưa khép kín các phần sau trên UI điện thoại thật của bản build cuối:**
    1. **Quy trình `QT-KT-01` đủ 16 bước → Lắp đặt → Bảo trì `BM-11`**: chưa chạy đủ vai trò `TECHNICAL_MANAGER`, `ACCOUNTING` (xác nhận cọc ≥ 30 triệu để phân công `site_workflows`), `MATERIALS`, `MAINTENANCE`, hoàn thành checklist lắp đặt có ảnh và phiếu bảo trì `BM-11` có chữ ký.
    2. **Loạt tính năng vá lỗi `BD_GAP` / `PARTIAL` sau ngày 30/12**: `CARE-08/09` (lịch chăm sóc lại & nhắc đúng giờ), `CARE-11` (trạng thái chăm sóc), `SV-21/25` (Admin duyệt GPS ngoại lệ & đổi lịch qua UI), `INS-01/10/11` (kế hoạch lắp đặt & chặn hoàn thành mốc khi thiếu checklist qua UI), `MT-17` (Admin xem chi tiết bảo trì), `X-06` (hết hạn token tự về đăng nhập), `X-07` & `LEAD-06` (bấm thông báo mở đúng deep-link hồ sơ), `HO-09` (nhập/hiển thị SĐT kỹ thuật), `CON-04` (báo thiếu từng trường kích thước phương án) — đa số mới xác minh ở mức unit/API, chưa kiểm chứng trọn trên UI thiết bị thật.
    3. **Thao tác UI `Nhập Excel` trên điện thoại**: file mẫu đã đẩy sẵn vào `/sdcard/Download/qa_leads_valid.xlsx` và `qa_leads_invalid.xlsx`, API `POST /admin/leads/bulk` đã pass, nhưng chưa bấm hoàn tất luồng chọn file & import trên tab `Nhập Excel` của app.
    4. **Giao diện Khách hàng có dữ liệu thật**: chưa chụp và kiểm tra lại đủ các màn `Dự án`, `Tiến độ`, `Kỹ thuật`, `Bảo trì` của tài khoản `ml3010876f54ad47fe9033ed1bb04d2190` trên POCO C40 sau khi hoàn tất đổi mật khẩu lần đầu.
- **Cần làm để đóng:** Tạo 1 dự án mới hoàn chỉnh qua UI điện thoại thật từ đầu đến cuối (Lead → Bảo trì) trên bản build cuối cùng (APK Release).

#### `GAP-09` · `[P1 · INCOMPLETE · QA/E2E]` — Chưa phủ E2E các nhánh nghiệp vụ rẽ ngoài nhánh `GLASS` 4 tầng
- **Bằng chứng thực tế (từ [e2e_testcases.md](../finish/A/e2e_testcases.md) và [review_block_release.md](../finish/B/review_block_release.md)):**
  - Chưa kiểm thử E2E thực tế trên thiết bị thật các nhánh:
    - **Thang hố gạch (`MASONRY`)** (bỏ khung/kính, quy tắc sill ốp gạch vs ốp đá).
    - **Nhà cải tạo** (không có bản vẽ, KD & KT khảo sát hiện trạng).
    - **Công trình ≥ 7 tầng** có nhiều lượt đo trung gian (`L2a`, `L2b`, ...).
    - **Kiểm định không đạt / kiểm định lại** và **hố PIT không đạt cần khắc phục**.
    - Hai ca từng bị `NOT_RUN`: **`MT-03`** (chặn Vật tư chuyển bảo trì khi chưa thu đủ 10% cuối) và **`AI-04`** (cảnh báo Admin mỗi ngày 1 lần khi lịch bảo trì quá hạn).
- **Cần làm để đóng:** Chạy bổ sung tối thiểu 1 dự án phụ nhánh `MASONRY` / nhà cải tạo và 2 ca âm tính `MT-03`, `AI-04`.

#### `GAP-10` · `[P1 · INCOMPLETE · Mobile/Field QA]` — Chưa kiểm thử thực địa (GPS/Camera ngoài trời) và độ tin cậy thông báo nền Android
- **Bằng chứng thực tế:**
  - Các bài test GPS & ảnh trên POCO C40 hiện mới kiểm thử trong phòng / qua API; chưa xác minh độ chính xác GPS ngoài trời ngưỡng `≤ 50m`, ngoại lệ mất tín hiệu GPS thực tế, và trải nghiệm camera chụp ảnh ký hợp đồng/khảo sát/bảo trì trên máy thật.
  - Theo `DEC-013`, v1 chấp nhận cơ chế không dùng Firebase (poll 3s foreground, WorkManager 15 phút background), nhưng **chưa đo thực tế độ trễ/độ tin cậy** khi điện thoại khóa màn hình dài, vào Doze Mode, khởi động lại máy, hoặc bị cơ chế tiết kiệm pin của OEM Android (Xiaomi MIUI, Samsung, OPPO) hạn chế chạy nền.
- **Cần làm để đóng:** Thực hiện 1 lượt kiểm thử thực địa ngoài trời (GPS + Camera) và kiểm thử thông báo nền khi tắt màn hình > 20 phút / bật lại máy trên POCO C40.

---

### Nhóm IV — Lỗi & Chi tiết hoàn thiện UI/UX Mobile còn tồn đọng

#### `GAP-11` · `[P1 · INCOMPLETE · Mobile UX]` — Còn chuỗi tiếng Anh thô trên banner thông báo Android và màn `Thông báo`
- **Bằng chứng thực tế (ảnh chụp trực tiếp trên POCO C40 lúc 13:56–15:04):**
  - Banner thông báo local Android (`android_push_notifications.dart`) hiển thị tiêu đề tiếng Anh gốc: **`"Care Insight"`**, **`"Visit Scheduled"`**, **`"Contract Request Decision"`** thay vì tiếng Việt tự nhiên.
  - Danh sách trong màn `Thông báo` hiển thị tiêu đề enum thô **`"ADDRESS CHANGE"`** (chưa được ánh xạ trong `WorkspaceData._values` tại [workspace_data.dart](../../../mobile/lib/modules/shared/workspace_data.dart)).
- **Cần làm để đóng:** Bổ sung ánh xạ tiếng Việt cho toàn bộ `kind` / `type` thông báo trong cả `WorkspaceData._values` và `android_push_notifications.dart`, kèm unit test.

#### `GAP-12` · `[P2 · INCOMPLETE · Mobile UI Polish]` — Ba chi tiết giao diện nhỏ trên màn 360dp & khởi động
- **Bằng chứng thực tế (quan sát trực tiếp trên POCO C40 360×825dp):**
  1. Trên [engineer/dashboard/screen.dart](../../../mobile/lib/modules/engineer/dashboard/screen.dart), nút **`"Check-in GPS"`** trong hàng 2 nút cạnh `"Xem lịch"` bị cắt thành **`"Check-in ..."`** ở độ rộng 360dp.
  2. Màn splash native Android ([launch_background.xml](../../../mobile/android/app/src/main/res/drawable-v21/launch_background.xml)) vẫn là nền đen tuyền với logo vuông vàng, chưa đồng nhất với giao diện **mặc định Sáng** vừa cập nhật.
  3. Lượt script tự động kiểm thử nút đổi Sáng/Tối ở màn Đăng nhập (`theme_04`) mới xác nhận mượt chiều `Sáng → Tối` (chiều `Tối → Sáng` đã xác nhận mượt qua menu `Tài khoản` và `Hồ sơ & Hiển thị`); nên bấm xác nhận trực tiếp lại bằng tay nút mặt trời trên màn Đăng nhập cho chắc chắn 100%.

---

### Nhóm V — Nghiệp vụ thương mại & Cấu hình Production thực tế (`HUMAN_REQUIRED`)

#### `GAP-13` · `[P0 · HUMAN_REQUIRED · Product/Khách hàng]` — Chứng từ thương mại `BD-02` vẫn là `"DỰ THẢO"` & chưa có bảng giá thật
- **Bằng chứng thực tế (từ [forms.md](../finish/B/forms.md) Bảng 3, Bảng 5 & [DecisionLog.md](../../governance/DecisionLog.md) `DEC-016`):**
  - Khách hàng **chưa cung cấp bộ file mẫu thật** (`.docx`/`.pdf`/`.dwg` cho `BG-01`, `HD-01`, `PL-01`, `DNTT-01`, `XNTT-01`, `BV-01`; `PRC-07 = CHƯA CÓ — GIỮ MẪU ĐỀ XUẤT`), nên mọi tài liệu Word/PDF hệ thống xuất ra vẫn mang nhãn **"DỰ THẢO — CHỜ XÁC NHẬN"**.
  - **Bảng giá chi tiết (`Bảng 5B` trong `forms.md`) còn để trống** và DB `dev3` chưa có bảng giá chính thức nào được kích hoạt sẵn cho Sale lập báo giá thật.
  - Mục **`SCP-06`** trong `forms.md` (xác nhận v1 chạy nội bộ giữ nhãn `DỰ THẢO` hay bắt buộc gỡ nhãn để phát hành chính thức ra khách) hiện **vẫn bỏ trống**.
- **Cần làm để đóng:** Chủ dự án chốt rõ `SCP-06` (nếu phát hành nội bộ giai đoạn 1 thì ghi nhận rõ giới hạn; nếu phát hành chính thức ra khách hàng thì cung cấp bảng giá + bộ mẫu thật để cập nhật renderer và đối chiếu 1-1).

#### `GAP-14` · `[P1 · HUMAN_REQUIRED · Ops/DevOps]` — Thiếu chuẩn bị hạ tầng khi đóng gói chuyển sang Server Production chính thức
- **Bằng chứng thực tế (từ `DEC-017`, `DEC-018` và kiểm tra trực tiếp `dev3`):**
  - Chủ dự án xác nhận `dev3` chỉ là máy dev cho AI agent và sau này sẽ đóng gói Docker image chạy trên server khác; các mục cấu hình sau vẫn còn mở cho môi trường Production thật:
    - **`INF-03` (Tên miền API Production chính thức):** chủ dự án ghi *"Cái này tôi sẽ cấu hình sau"*.
    - **Xoay vòng bộ secret `.env`** (`POSTGRES_PASSWORD`, `METALIFT_DB_PASSWORD`, `JWT_SECRET_KEY`, `REFRESH_TOKEN_PEPPER`): chủ dự án cần tự thiết lập riêng trên server Production (không tái sử dụng secret từ `dev3`).
    - **Định danh phiên bản image & Rollback (`INFRA-DEPLOY-TRACE-001`):** hiện `compose.yaml` dùng tag `metalift-server:latest`, chưa gắn tag version/commit cố định; cần quy ước tag rõ ràng khi xuất image sang server Production.
    - **Giám sát & Cảnh báo (`INF-11` đang để trống / `INFRA-MONITORING-001`):** chưa có giám sát uptime, lỗi 5xx, trạng thái worker/Ollama, hạn SSL hay dung lượng đĩa (riêng `dev3` hiện đã dùng **`67%`** — `34G/54G`).
    - **CI/CD:** repository chưa có `.github/workflows/` để tự động chạy lint/test/build chặn lỗi hồi quy trước khi merge.
- **Cần làm để đóng:** Thiết lập checklist triển khai Production riêng (domain, `.env` secret mới, image gắn tag phiên bản, monitoring tối thiểu, và bổ sung CI workflow nếu team vận hành lâu dài).

#### `GAP-15` · `[P1 · HUMAN_REQUIRED · Product/Ops]` — Chưa có Firebase Cloud Messaging (`FCM_SERVICE_ACCOUNT_JSON`) cho thông báo tức thời
- **Bằng chứng thực tế:** `FCM_SERVICE_ACCOUNT_JSON` trên `dev3` đang là `False` (không cấu hình).
- **Trạng thái theo quyết định:** `DEC-013` đã chấp nhận dùng cơ chế poll không cần Firebase cho bản v1; tuy nhiên nếu trong quá trình thử nghiệm thực tế thấy độ trễ nền ≥ 15 phút (hoặc bị MIUI/OEM chặn) ảnh hưởng tới Sale/Kỹ thuật thì bắt buộc phải cấp cấu hình Firebase Production để kích hoạt push tức thời.

---

### Nhóm VI — Lỗi kiểm định & Mâu thuẫn trong hệ thống Tài liệu

#### `GAP-16` · `[P1 · INCOMPLETE · Docs/Tooling]` — Bộ kiểm định tài liệu `tools/metalift_docs/validate.py` đang `FAIL`
- **Bằng chứng thực tế (chạy trực tiếp lúc 15:11–15:12):**
  - `python3 tools/metalift_docs/validate.py` trả **`overall_status: FAIL`**, **`release_status: BLOCKED`**, **`render_status: BLOCKED`**:
    1. **`29` liên kết hỏng (`broken_local_links`)** trong `docs/reports/qa/PRODUCTION_READINESS_REPORT.md` vì trỏ trực tiếp tới đường dẫn ngoài workspace (`/home/daovanhung/.local/state/metalift/qa/QA-20261229-1621/evidence/...`).
    2. **Self-test `python -m unittest tools.metalift_docs.test_validate` lỗi `2/10` bài test:**
       - `test_current_document_inventory_and_traceability_validate`: fail do `overall_status == FAIL` (từ 29 link trên).
       - `test_release_gate_stays_blocked_without_decisions_and_render_evidence`: fail (`AssertionError: 0 not greater than 0`) vì bảng đầu `OpenIssues.md` đã đổi các mục P0 sang `RESOLVED` nhưng unit test vẫn giả định còn `open_p0_issues > 0`.
    3. Chạy trực tiếp `python3 tools/metalift_docs/release_check.py` gặp `ModuleNotFoundError: No module named 'tools'` (phải chạy qua `python3 -m tools.metalift_docs.release_check`).
- **Cần làm để đóng:** Sửa 29 đường dẫn ngoài workspace trong `PRODUCTION_READINESS_REPORT.md` (chuyển sang đường dẫn nội bộ hoặc ghi chú tĩnh không dùng hyperlink hỏng) và cập nhật `test_validate.py` đồng bộ với trạng thái sau `DEC-010..DEC-019`.

#### `GAP-17` · `[P1 · INCOMPLETE · Docs]` — Mâu thuẫn nội bộ giữa `DecisionLog.md`, `OpenIssues.md` và `ReadinessMatrix.md`
- **Bằng chứng thực tế:**
  - [docs/governance/OpenIssues.md](../../governance/OpenIssues.md): **bảng tổng hợp ở đầu tệp** đã đánh dấu `OI-QA-001`, `OI-M01`, `OI-M02`, `OI-Q01` → `OI-Q13` là **`RESOLVED`** (theo `DEC-010..DEC-015`), **nhưng toàn bộ 14 mục mô tả chi tiết ngay bên dưới trong chính tệp đó vẫn giữ `Status: OPEN`** và nội dung cũ chưa chốt!
  - [docs/governance/ReadinessMatrix.md](../../governance/ReadinessMatrix.md): vẫn ghi toàn bộ các mục Q01–Q13, Contract/Project, RBAC, Privacy, Business approval là **`BLOCKED / NOT RECORDED`** — mâu thuẫn trực tiếp với [DecisionLog.md](../../governance/DecisionLog.md) (`DEC-010` → `DEC-019`).
  - **`OI-DOC-005` (`P2 · OPEN`)**: tài liệu chi tiết API `AD01`/`AD02` vẫn tham chiếu thư mục template `create_dd_api` không có trong repo.
  - Một số tệp báo cáo cũ (ví dụ [docs/reviews/finish/A/e2e_testcases.md](../finish/A/e2e_testcases.md) dòng 5) vẫn còn đường dẫn tên file cũ `docs/bd/bd.md`, `QT-KT-01_...` (chưa cập nhật tiền tố `0.`, `1.`, `2.`).
- **Cần làm để đóng:** Đồng bộ phần chi tiết `OpenIssues.md` và bảng `ReadinessMatrix.md` theo đúng `DEC-010..DEC-019`, đồng thời dọn `OI-DOC-005` và các liên kết cũ.

---

## 3. Các hạng mục đã chốt hoãn sang sau v1 (`OUT_OF_SCOPE / DEFERRED`)

Các mục dưới đây **không chặn phát hành v1** theo phê duyệt của Chủ dự án trong [forms.md](../finish/B/forms.md) và [DecisionLog.md](../../governance/DecisionLog.md), nhưng vẫn là phần **chưa hoàn thiện của tầm nhìn đầy đủ sản phẩm** để theo dõi cho giai đoạn v2:

| Hạng mục | Quyết định | Ghi nhận hiện tại |
|---|---|---|
| **Gọi điện VoIP & Ghi âm cuộc gọi trong app (`HO-10`)** | `DEC-015` / `SCP-03` | Hoãn sang giai đoạn nghiên cứu sau v1; hiện mở trình gọi mặc định (`tel:`) + chat + ghi chú chăm sóc. Đã lưu hướng dẫn kiến trúc tại [VOIP_CALL_RECORDING_NOTE.md](../../notes/VOIP_CALL_RECORDING_NOTE.md). |
| **Pha `L4` (đo thực tế từng thang & TP Kỹ thuật duyệt bản vẽ chính thức)** | `DEC-016` / `PRC-08` | Chưa phát triển; dời sang giai đoạn sau v1. |
| **Nghiệm thu trực quan `46` trang sơ đồ Draw.io (`OI-DOC-004`)** | `DEC-012` | Hiện `0/46` trang pass visual QA; không coi là điều kiện chặn Go-Live v1, rà soát song song sau. |
| **SMS OTP cho khách hàng tự đăng ký** | `DEC-014` / `SCP-02` | Thay thế bằng luồng khách hàng tự đăng ký thông tin cơ bản → Admin duyệt và phân công Sale chăm sóc (đã có API & UI). |

---

## 4. Thứ tự ưu tiên xử lý đề xuất trước khi bàn giao chính thức

1. **Làm sạch & hoàn thiện nhanh về kỹ thuật (có thể làm ngay):**
   - Sửa `GAP-11` (Việt hóa `"Care Insight"`, `"Visit Scheduled"`, `"Contract Request Decision"`, `"ADDRESS CHANGE"`), `GAP-12` (nút `"Check-in GPS"` 360dp + splash nền sáng), `GAP-06` (message 404 của `api_gu12` và dọn field ngân hàng nếu không cần tương thích ngược).
   - Sửa `GAP-16` & `GAP-17` (dọn 29 link ngoài workspace, cập nhật `test_validate.py`, đồng bộ `OpenIssues.md` và `ReadinessMatrix.md` để `validate.py` trả `PASS`).
2. **Đóng gói lại & đồng bộ môi trường test (`GAP-01`, `GAP-02`, `GAP-07`):**
   - Commit gọn mã nguồn trên nhánh `develop`.
   - Chạy `pytest` trên PostgreSQL QA cô lập đạt **`0 skipped`**.
   - Build lại **Web PWA** + deploy lên `/var/www/metalift-web` và test trên **Firefox** (desktop + mobile).
   - Build lại **`app-release.apk` + `app-release.aab` (`1.0.0+10`)** từ commit cuối.
3. **Chạy E2E nghiệm thu cuối & dọn DB (`GAP-08`, `GAP-09`, `GAP-10`, `GAP-04`):**
   - Chạy trọn luồng 1 dự án mới trên bản APK Release (đủ `QT-KT-01` 16 bước → Lắp đặt → Bảo trì `BM-11`, `Nhập Excel` qua UI, kiểm tra giao diện Khách hàng, kiểm thử thực địa GPS/Camera & thông báo nền Doze) + 1 dự án phụ nhánh `MASONRY` (`MT-03`, `AI-04`).
   - Sau khi pass, dọn sạch dữ liệu QA trên `dev3` theo đúng `DEC-019`.
4. **Cần Chủ dự án quyết định / thực hiện (`GAP-03`, `GAP-05`, `GAP-13`, `GAP-14`, `GAP-15`):**
   - **AI (`GAP-05`):** Quyết định nâng cấp hạ tầng GPU/CPU hoặc đổi endpoint LLM tiếng Việt đủ năng lực thay `qwen2.5:1.5b` để chấm điểm chăm sóc Sale đạt chất lượng thật.
   - **Thương mại (`GAP-13`):** Chốt `SCP-06` (nội bộ giữ nhãn `DỰ THẢO` hay cung cấp bảng giá + mẫu thật để phát hành chính thức).
   - **iOS (`GAP-03`):** Build & ký `.ipa` trên macOS/Xcode và kiểm thử trên iPhone thật.
   - **Server Production (`GAP-14`, `GAP-15`):** Chốt domain chính thức, cấu hình `.env` secret riêng, monitoring/cảnh báo và quyết định có bật FCM Production hay không.
