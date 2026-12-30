# Walkthrough — Kiểm thử E2E Meta Lift (`QA-E2E-20261230`)

## 1. Tổng quan kết quả

- **Môi trường:** POCO C40 (`12b304f9`, Android 11, 720×1650, `ADBKeyBoard`, GPS & camera thật) ↔ Server `https://metalift.s2w.click` (dev3 `100.86.86.86`).
- **Phạm vi:** Toàn bộ luồng theo thứ tự BD: `bd.md` → `QT-KT-01` (16/16 bước) → `BD-02` → Nhắc lịch bảo trì `D-3..D-0` → Hoàn tất `BM-11` → Khách hàng đánh giá KTV bảo trì (`MT-15`, tính năng mới Phương án A) → Khôi phục đồng hồ thật (`X-08`).
- **Bảng test case chi tiết:** [e2e_testcases.md](file:///home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/e2e_testcases.md)
- **Đánh giá phát hành:** **`NOT_READY_FOR_FULL_RELEASE`** (còn 9 mục `BD_GAP` và 7 mục `PARTIAL` đã liệt kê minh bạch bên dưới; tuy nhiên **không còn lỗi `FAIL` chặn luồng cốt lõi** trên QT-KT-01, thanh toán 4 đợt và bảo trì).

| Trạng thái | Số lượng | Tỷ lệ (/149) | Ghi chú |
|---|---:|---:|---|
| **`PASS`** | **131** | **87.9%** | Đã xác minh trực tiếp qua chạm UI thật + đối chiếu DB/API |
| **`PARTIAL`** | **7** | **4.7%** | `LEAD-06`, `CON-04`, `HO-09`, `SV-07`, `MT-17`, `X-06`, `X-07` |
| **`BD_GAP`** | **9** | **6.0%** | `CARE-08`, `CARE-09`, `CARE-11`, `HO-10`, `SV-21`, `SV-25`, `INS-01`, `INS-10`, `INS-11` |
| **`FAIL`** | **0** | **0.0%** | Mọi bug chặn phát hiện trong quá trình chạy đều đã được sửa & kiểm chứng lại |
| **`NOT_RUN`** | **2** | **1.3%** | `MT-03`, `AI-04` (tùy chọn *"dự án phụ, nếu có"*) |
| **Tổng đã thực thi** | **147 / 149** | **98.7%** | |

---

## 2. Đối chiếu dữ liệu thực tế cuối đợt trên dev3

### 2.1. Công trình & quy trình QT-KT-01
- **Dự án A:** `0737904f-f4ac-49a1-acbf-3e445e81cc96` → `stage = COMPLETED`, `completed_at IS NOT NULL`.
- **Site A:** `9b008157-c7c5-4e3b-aaf5-607deb99905e` (`GLASS`, 4 tầng) → `current_step = 16/16`, `inspection_passed_at = true`, `handed_over_at = true`, `service_accepted_at = true`.
- **Đợt hàng đã ghi nhận:** `FRAME`, `ELEVATOR`, `GLASS` (đều kèm ảnh camera thật).
- **Biểu mẫu đã gửi:** `BM-01` → `BM-09` (bàn giao `v4`/`v6`), `BM-10` (2 phát sinh: khe hở `55mm` do `TP` phân định `HOMEOWNER` — `INS-06`, và `Kính xước 1 tấm` đã cập nhật `DONE` `1,500,000 VND` — `INS-13`), `BM-11` template `GLASS` v1 `ACTIVE` + bản ghi thực thi hoàn tất.
- **Đánh giá khảo sát (`visit_feedback`):** 3/3 lượt `L1`, `L2`, `L3` đều `5/5 sao` (`SV-17/18/24/28`).

### 2.2. Đối soát tài chính 100% (`434,500,000 VND`)

| Đợt | Yêu cầu thanh toán (`status`) | Ngưỡng | Số tiền (VND) | Lũy kế (VND) | Phiếu thu (`confirmed`) |
|---|---|---:|---:|---:|---|
| `DEPOSIT` | `ISSUED` | 0% | 30,000,000 | 30,000,000 | Đã xác nhận (`t`) |
| `PRODUCTION` | `SATISFIED` | 40% | 143,800,000 | 173,800,000 | Đã xác nhận (`t`) |
| `DELIVERY` | `SATISFIED` | 90% | 217,250,000 | 391,050,000 | Đã xác nhận (`t`) |
| `HANDOVER` | `SATISFIED` | 100% | 43,450,000 | 434,500,000 | Đã xác nhận (`t`) |
| **Tổng cộng** | | **100%** | **434,500,000** | **434,500,000** | **4/4 đã xác nhận** |

### 2.3. Bảo trì, nhắc lịch & đánh giá KTV bảo trì (`MT-01..16`)
- **Lịch bảo trì đầu tiên:** `4b0da49e-0756-4ed1-891a-0aeab4d64734` (`2027-02-28`, `COMPLETED`, `completed_at = 2027-02-28 02:16:06Z`).
- **Hồ sơ `BM-11` (`service_records`):** `5/5` hạng mục đạt, **`photo_count = 5`** (ảnh camera thật), **`kh_sig = true`**, **`bt_sig = true`**, **`next_scheduled_at = 2027-04-28`**.
- **Nhắc lịch (`service_reminder_outbox`):**
  - Đợt `2027-02-28`: **4/4 `SENT`** đúng `09:05 ICT` (`2027-02-25` → `2027-02-28`).
  - Đợt kế tiếp `2027-04-28`: **4/4 `PENDING`** tự tạo (`2027-04-25` → `2027-04-28`).
- **Đánh giá KTV bảo trì (`service_feedback`):** `dcc7f5ba-4668-4544-9c79-a8e01ca59b4a` → **`5/5 sao`**, gắn đúng `BT` (`22c30e97-...`), nội dung: *"KTV bảo trì đúng giờ, vệ sinh sạch sẽ, kiểm tra rất kỹ càng và nhiệt tình!"*. Gửi trùng trả **`409 ML-REQ-009`** (`MT-16`).

### 2.4. Phân quyền & bảo mật (`X-02`, `X-03`)
- `SB` (Sale không được giao) `GET /api/v1/sites/9b008157-.../workflow` → **`403 ML-AUTH-004`**.
- `KH` `GET /api/v1/contracts/85bb11fe-.../payments` → **`403 ML-AUTH-004`**.

---

## 3. Các lỗi đã phát hiện & sửa trong phiên này

*(Các lỗi/tính năng phiên trước gồm `MT-15` migration/API/UI, `commercial.py`, `qt_kt_workflow.py` skew, `config.py` 422, `database.dart`, `android_push_notifications.dart` đều được giữ nguyên.)*

| Mã | Mức độ | Mô tả & Nguyên nhân gốc | Tệp sửa | Xác minh |
|---|---|---|---|---|
| **#24** | High | Không có UI cập nhật tọa độ GPS công trình (`SV-02`) | [screen.dart](file:///home/daovanhung/Desktop/Develop/Meta_Lift/mobile/lib/modules/engineer/survey_checkin/screen.dart) | Verified live (`21.1097243, 105.8655544`) |
| **#25** | High | `_WorkflowFormDialog` tự đóng khi gửi offline/mất mạng (`X-04`) | [site_workflow_screen.dart](file:///home/daovanhung/Desktop/Develop/Meta_Lift/mobile/lib/modules/shared/site_workflow_screen.dart) | Verified live cả khi mất Wi-Fi & rớt mạng thật ở `BM-06` |
| **#26** | High | Thẻ `SITE_VISIT_COMPLETED` & thẻ dự án lồng nhau ở `KH` không bấm được (`SV-17/18/24/28`) | [workspace_feature_screen.dart](file:///home/daovanhung/Desktop/Develop/Meta_Lift/mobile/lib/modules/shared/workspace_feature_screen.dart) | Verified live (3/3 L1/L2/L3 rated 5★) |
| **#28** | **Critical** | `ensure_payment_request` trừ trùng `30M` cọc khi tính đợt `40%` (`113.8M` thay vì `143.8M`) | [commercial.py](file:///home/daovanhung/Desktop/Develop/Meta_Lift/backend/app/modules/commercial.py) | Deployed dev3 + verified cả `40%`, `90%` (`217.25M`), `100%` (`43.45M`) |
| **#29** | Medium | `_GapDecisionDialog` thiếu `onChanged: (_) => setState(() {})` nên nút `Lưu kết luận` không tự bật | [site_workflow_screen.dart](file:///home/daovanhung/Desktop/Develop/Meta_Lift/mobile/lib/modules/shared/site_workflow_screen.dart) | `flutter analyze` + `flutter test` (`75/75`) + APK cuối |
| **#30** | **Critical** | `UPDATE site_workflow_issues` bị **HTTP 500 `AmbiguousParameter`** do dùng `:status` 2 lần không `CAST` (`INS-13`) | [qt_kt_workflow.py](file:///home/daovanhung/Desktop/Develop/Meta_Lift/backend/app/modules/qt_kt_workflow.py) | Deployed dev3 (`f5b26317...`) + verified `Kính xước 1 tấm → DONE` |
| **#31** | **Blocker** | `SA` gửi `BM-09` bàn giao bước 14 luôn bị **`403 Forbidden`** do tiêm `houseType`/`elevatorType` và làm rơi `manualRunPassed`/`inspectionPassed`/`automaticRunStable` | [site_workflow_screen.dart](file:///home/daovanhung/Desktop/Develop/Meta_Lift/mobile/lib/modules/shared/site_workflow_screen.dart) | APK mới + verified `BM-09 v4` & tự tạo nháp `HANDOVER 43,450,000` |
| **#32** | High (Infra) | `/etc/nginx/sites-available/metalift` thiếu `client_max_body_size` (mặc định 1 MB) gây **`HTTP 413`** với ảnh camera thô (`PAY-07`, `MT-12`) | dev3 `/etc/nginx/sites-available/metalift` (`32m`, backup đã lưu) | `nginx -t`, reload, verified ảnh camera thật `PAY-07` & 5 ảnh `MT-12` |
| **#33** | High | Khi `KT`/`TP` lưu lại `BM-09`, mobile làm rơi `handoverEvidenceRefs` của `SA` gây `409 Conflict` khi đóng bước 14 | [site_workflow_screen.dart](file:///home/daovanhung/Desktop/Develop/Meta_Lift/mobile/lib/modules/shared/site_workflow_screen.dart) | `flutter analyze` + `flutter test` (`75/75`) + APK cuối |

- **Artifact build cuối cùng:**
  - Backend dev3 (`qt_kt_workflow.py` SHA-256): `f5b263177d5428608f303e352a4a9368f8087c6bfe222a5930ddf5ed74234ebe`
  - Android QA APK (`https://metalift.s2w.click`, `75/75` unit/widget tests pass, `flutter analyze` 0 issue, SHA-256): `e959f5fe4e832264b6fb6a9719fd66d68492bc0e6c246562466527c8612b75df`

---

## 4. Bằng chứng hình ảnh tiêu biểu

````carousel
![Đợt hàng ELEVATOR và BM-07 v4 (INS-04)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/INS-04_elevator_delivery.png)
<!-- slide -->
![Xác nhận thanh toán lũy kế 90% = 391.050.000 VND (PAY-06)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/PAY-06_confirmed_391m.png)
<!-- slide -->
![Xác nhận thanh toán lũy kế 100% = 434.500.000 VND (PAY-07)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/PAY-07_confirmed_434m.png)
<!-- slide -->
![TP Kỹ thuật kết luận khe hở 55mm (INS-06)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/INS-06_tp_gap_decision.png)
<!-- slide -->
![Hoàn tất bước 14 sang bước 15 Chuyển bảo trì (INS-16)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/INS-16_step14_complete.png)
<!-- slide -->
![Khách hàng xem tiến độ công trình (INS-17)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/INS-17_kh_project_timeline.png)
<!-- slide -->
![Đủ 4 nhắc lịch bảo trì 09:05 ICT từ 25/02 đến 28/02/2027 (MT-06..09)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/MT-09_bt_notifications_relogin.png)
<!-- slide -->
![Hoàn tất BM-11 đủ 5 ảnh, 2 chữ ký và tạo lịch 2027-04-28 (MT-14)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/MT-14_completed_success.png)
<!-- slide -->
![Khách hàng đánh giá 5/5 sao KTV bảo trì (MT-15)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/MT-15_rated_success.png)
<!-- slide -->
![Mở lại lượt đã đánh giá: chỉ đọc, không còn nút gửi trùng (MT-16)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/MT-16_reopened_readonly.png)
<!-- slide -->
![Lịch kế tiếp 28/04/2027 chặn đánh giá sớm (MT-16)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/MT-16_early_rating_blocked.png)
<!-- slide -->
![Tổng quan Admin mốc M14 (AI-05)](/home/daovanhung/.gemini/antigravity/brain/08ef982a-d621-42d6-b2c2-f4ee9df1ffce/evidence/AI-05_admin_overview_M14.png)
````

---

## 5. Khôi phục đồng hồ thật (`X-08`)

- **dev3 (`100.86.86.86`):** `sudo timedatectl set-ntp true` + `chronyc makestep` → `200 OK`, `NTP service: active`.
  - Host: `Wed 2026-12-30 13:44:36 UTC` (khớp PC `2026-12-30 13:44:30 UTC`).
  - `metalift-server-1`, `metalift-worker-1`, `metalift-postgres-1`: cùng `Wed Dec 30 13:44:37 UTC 2026`.
  - Health: `https://metalift.s2w.click/health/live` = `200`, `https://metalift.s2w.click/health/ready` = `200`.
- **POCO C40 (`12b304f9`):** `Wed Dec 30 20:44:02 +07 2026`, `auto_time=1`, `auto_time_zone=1`, `location_mode=3`.

---

## 6. Các gap & hạng mục cần hoàn thiện trước production

1. **`BD_GAP` (9):**
   - `CARE-08`, `CARE-09`, `CARE-11` (chăm sóc nâng cao / automation chưa triển khai theo BD).
   - `HO-10` (chưa có VoIP / ghi âm cuộc gọi trong app).
   - `SV-21`, `SV-25` (Bug #27: Admin API `/admin/visit-schedule-change-requests` & `/admin/site-visit-location-reviews` đã có nhưng chưa nối UI mobile Admin).
   - `INS-01`, `INS-10`, `INS-11` (`installation_checklist_templates = 0` sau reset, chưa có UI Admin quản trị template và API upload ảnh checklist).
2. **`PARTIAL` / UX nổi bật (7):**
   - `MT-17`: Admin timeline đã hiện `Bảo trì | COMPLETED`, backend `ad51` đã trả `feedback`/ảnh/chữ ký nhưng UI mobile Admin chưa có thẻ mở rộng xem chi tiết ảnh, chữ ký và nhận xét KH.
   - `X-06`: Khi access/refresh token hết hạn sau dịch giờ dài, app không treo nhưng hiển thị lỗi thô `"Yêu cầu cần access token hợp lệ."` thay vì tự chuyển về màn Đăng nhập.
   - `X-07` & `LEAD-06`: Thông báo OS (`metalift_server_notifications`) hiện live đúng nhưng bấm vào thông báo chưa deep-link tới đúng hồ sơ.
   - `HO-09`: Chưa có ô nhập/sửa số điện thoại nhân sự trên UI Admin.
   - Lưu ý thêm: `maintenance_execution/screen.dart` gửi `performedAt` từ đồng hồ điện thoại (nên ưu tiên giờ server `datetime.now(UTC)`); `Lập lịch bảo trì` cộng 2 tháng từ ngày điện thoại (`28/02/2027`) thay vì ngày server (`15/03/2027`).
3. **`NOT_RUN` (2):** `MT-03`, `AI-04` (phụ thuộc tạo dự án phụ chưa thanh toán đủ 10% hoặc để lịch bảo trì quá hạn).
4. **Trạng thái Git:** Thay đổi local đang ở trạng thái uncommitted trên nhánh `develop` (chưa commit/push theo yêu cầu).
