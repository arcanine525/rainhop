# DESIGN.md — Rainhop (Ếch Qua Mưa) · Concept 01

Tài liệu định hướng thị giác cho cả **Concept Board tĩnh** ([mock-up.html](mock-up.html)) lẫn **bản game Godot 4 (2D side-view)**.

> **Lưu ý quan trọng về phép chiếu:** [mock-up.html](mock-up.html) là concept board minh họa cảm xúc, bảng màu, nhân vật và các trạng thái bằng góc nhìn phối cảnh 3/4. Bản game Godot 4 sử dụng **phép chiếu 2D nhìn ngang (side-view)** trên một mặt phẳng gameplay duy nhất để bảo đảm người chơi đọc khoảng cách và độ cao chính xác (xem [README.md](README.md)).

---

## 1. Nhận diện & không khí

- **Game:** Rainhop — *Ếch Qua Mưa* (Concept 01).
- **Cảm xúc:** êm dịu, đáng yêu, hơi căng thẳng khi mặt nước dâng sát chân.
- **Quy tắc tương phản nền–vật thể:**
  - Nền ao đêm xanh ngọc luôn **tối và ít chi tiết** (`--night-900` → `--night-700`).
  - Lá sen luôn **sáng và tách khối rõ hơn nền** (`--pad-500` → `--pad-100`).
  - Nhân vật ếch có silhouette tròn, bụng sáng và đôi mắt trắng nổi bật trên nền tối.
  - Vàng ấm (`--gold-400`, `--gold-200`) **chỉ dành cho** đom đóm, thưởng Perfect, cung dự báo ngắn và trạng thái kích hoạt.
  - Cam san hô (`--danger`) **chỉ xuất hiện** ở trạng thái cảnh báo lá sắp chìm.

---

## 2. Bảng màu (Color Tokens)

| Token | Giá trị | Vai trò trong Concept Board & Godot |
|---|---|---|
| `--night-900` | `#071e21` | Nền ngoài sâu nhất, vùng nước tối đáy màn hình |
| `--night-800` | `#0b2b2e` | Mặt ao đêm nền, chip HUD, viền bóng đổ |
| `--night-700` | `#0f3a3d` | Chuyển sắc bầu trời đêm / mặt nước giữa |
| `--jade-600` | `#2f7d6d` | Viền gân lá, chi tiết bóng ếch |
| `--jade-500` | `#3f9a82` | Điểm nhấn mặt nước, thân ếch |
| `--pad-500` | `#4da374` | Tông giữa lá sen / thân cuống sen |
| `--pad-300` | `#7fc98f` | Bề mặt sáng lá sen (tách rõ khỏi nền đêm) |
| `--pad-100` | `#b9e6c3` | Viền sáng mặt trên lá (đánh dấu mặt phẳng đáp) |
| `--water-300` | `#9adbc8` | Gợn nước, ánh trăng viền lá, vector kéo ngắm |
| `--gold-400` | `#f5c451` | Đom đóm, thưởng Perfect, trạng thái đang chọn |
| `--gold-200` | `#ffe9a8` | Lõi sáng đom đóm, các chấm cung dự báo ngắn |
| `--cream` | `#f2ead8` | Chữ chính (HUD, tiêu đề, thông số kỷ lục) |
| `--cream-dim` | `rgba(242,234,216,.62)` | Chữ phụ, nhãn đơn vị |
| `--cream-faint` | `rgba(242,234,216,.64)` | Chú thích thứ cấp (đạt độ tương phản đọc được) |
| `--hairline` | `rgba(242,234,216,.16)` | Đường chia mảnh |
| `--danger` | `#e8896b` | Vòng cảnh báo lá chìm, trạng thái nguy hiểm |

---

## 3. Chữ (Typography)

### Trên Concept Board HTML (`mock-up.html`)
Dùng font hệ thống để mở trực tiếp offline qua `file://`, không gọi mạng:
- **Serif (editorial):** `"Iowan Old Style", "Palatino Linotype", Palatino, Georgia, serif` — tiêu đề, ghi chú ý tưởng, khẩu hiệu.
- **Sans (HUD/hệ thống):** `-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif` — HUD, nút bấm, nhãn viết hoa giãn chữ `.14–.32em`, cỡ `10–15px`.

### Trong Game Godot 4 (Offline Bundle — bắt buộc)
Godot Web/mobile **không đọc được font hệ thống CSS**, vì vậy bắt buộc bundle file font `.ttf`/`.otf` có đầy đủ dấu tiếng Việt vào `res://assets/fonts/` (kèm file ghi nguồn/giấy phép SIL OFL):
- **HUD & UI đọc nhanh (Sans):** khuyến nghị **Be Vietnam Pro** (SemiBold / Bold cho số đo mét & đom đóm; Regular / Medium cho hướng dẫn & nút).
- **Tiêu đề / màn Game Over (Serif hoặc Display mềm):** khuyến nghị **Lora** hoặc **Merriweather** (hỗ trợ chuẩn dấu tiếng Việt) — hoặc dùng duy nhất 1 họ **Be Vietnam Pro** cho MVP để giảm dung lượng gói Web `.pck`.
- **Thang chữ trên viewport logic `540 × 960`**:
  - Số quãng đường HUD: `36px` Bold (tabular numbers nếu font hỗ trợ, tránh rung số khi tăng).
  - Bộ đếm đom đóm HUD: `24px` Bold, màu `--gold-400`.
  - Nhãn phụ HUD / gợi ý kéo: `16–18px` Medium, màu `--cream-dim`.
  - Tiêu đề Game Over: `38px`; nút Chơi lại: `22px` Bold, vùng chạm tối thiểu `64px` chiều cao.

---

## 4. Khoảng cách, Bo góc & Độ sâu

- Thang cơ sở `4px`: `4 / 8 / 16 / 24 / 40 / 64 / 96px`.
- Bo góc: `--radius-sm 6px` (chip nhỏ), `--radius-md 12px` (nút, panel), `--radius-lg 28px` (khung điện thoại concept board), `999px` (nút pill).
- Bóng khung concept board: `0 30px 80px rgba(0,0,0,.55)` + viền sáng mỏng phía trên.

---

## 5. Giải phẫu khung hình Game Godot 4 (2D Side-View, `540 × 960`)

Thứ tự lớp hiển thị từ sau ra trước (`z_index`):

1. **Bầu trời đêm & ánh trăng (`z = -30`)**: gradient dọc `--night-900` → `--night-700`, vầng trăng mờ góc trên phải, vài đốm sao nhỏ (parallax rất chậm `0.05×`).
2. **Lau sậy & bóng vườn xa (`z = -20`)**: silhouette tối `#0a2e31` ở đường chân trời nước (parallax `0.25×`).
3. **Mưa đêm nhẹ (`z = -10`)**: các vệt mưa mảnh `--water-300` độ mờ `15–20%`, số lượng ít để không nhiễu mắt; tự giảm mạnh khi bật `reduced_motion`.
4. **Thân / cuống lá sen (`z = 0`)**: các cuống mảnh hơi cong (`--pad-500` / `--jade-600`) vươn thẳng từ mặt nước lên giữ lá ở độ cao `Y ∈ [360, 620]`. Lá gần rộng có cuống chắc hơn; lá xa nhỏ có cuống mảnh hơn để phân biệt ngay bằng mắt.
5. **Mặt lá sen (`z = 10`)**:
   - Hình dáng elip dẹt nhìn ngang có mặt trên phẳng rõ ràng (`--pad-100` highlight cạnh trên giúp đọc chuẩn vị trí đáp `Y`), thân lá `--pad-300` → `--pad-500`, gân lá tối và bóng nước ngay dưới.
   - **Tâm đáp Perfect**: đánh dấu rất tinh tế bằng điểm sáng tâm gân hoặc giọt sương nhỏ chính giữa lá (không vẽ bia ngắm thô cứng).
   - **Cụm đom đóm trên lá xa**: hạt lõi `--gold-200` + quầng tròn mềm `--gold-400` bay dập dềnh nhẹ phía trên mặt lá xa.
6. **Cung dự báo ngắn & chỉ báo kéo (`z = 20`)**:
   - 5–6 chấm tròn `--gold-200` thu nhỏ và mờ dần theo ~30% đầu quỹ đạo (chỉ hiện khi `AIMING`).
   - Vòng điểm chạm gốc + vệt vector kéo mảnh màu `--water-300` ngay tại vị trí ngón tay ở vùng dưới (không che ếch và không che lá đích).
7. **Nhân vật ếch (`z = 30`)**: thân ngọc `--jade-500`, bụng kem `#cde8c2`, mắt trắng lớn dễ nhìn ở màn hình nhỏ; 6 pose tách biệt: `idle`, `aim_crouch` (nén người theo lực kéo), `jump_up` (duỗi chân), `fall_down`, `edge_save` (bám mép), `splash` (rơi nước).
8. **Mặt nước đáy & vùng kéo (`z = 40`)**: đường mặt nước tại `Y = 760` với ánh gợn mảnh `--water-300`; vùng tối `Y = 760..960` tạo không gian đặt ngón tay thoải mái không che lá.
9. **Hiệu ứng phản hồi (`z = 50`)**: vòng nước lan rộng, tia nước bắn khi đáp/rơi, vòng sáng vàng + chữ nổi `+1` / `+2` nhỏ gọn tự tan nhanh (không che hướng nhìn sang lá kế tiếp).
10. **HUD (`CanvasLayer`, safe-area aware)**:
    - Góc trên trái: Quãng đường (`12,4 m` + nhãn `QUÃNG ĐƯỜNG`).
    - Góc trên phải: Biểu tượng đom đóm + số đom đóm lượt hiện tại + nút tắt/bật âm thanh (`≥ 44×44px`).
    - Đáy màn hình (chỉ ở Lá 0 trước cú nhảy đầu): gợi ý ngắn *"Kéo ngược để ngắm · thả để nhảy"*, tự mờ đi ngay sau cú nhảy đầu tiên.

### Quy tắc cảnh báo lá chìm (không dùng thanh UI)
- Cảnh báo luôn diễn ra **trực tiếp trên chiếc lá đang đứng**:
  - `0%–45%`: lún đàn hồi khi đáp + gợn nước bình thường.
  - `45%–75%`: lá tụt dần theo cuống xuống nước, lớp phủ xanh thẫm + mép nước `--water-300` dâng lên trên lá.
  - `75%–100%`: lá rung nhẹ (giảm biên độ khi `reduced_motion`), 2 vòng cảnh báo màu `--danger` (`#e8896b`) tỏa ra quanh lá và viền lá chuyển ánh san hô.
- Tuyệt đối không đặt thanh progress bar đếm ngược trên HUD.

---

## 6. Hợp đồng Concept Board (`mock-up.html`) & Accessibility

- **Trạng thái xem trước tĩnh**: 3 nút `<button>` (`data-set-state` = `aim | flight | danger`) đổi `data-state` trên `#mock`; CSS bật đúng 1 nhóm `#g-aim / #g-flight / #g-danger`. Chú thích đáy trong mockup chỉ là nhãn mô tả trạng thái minh họa, không phải thanh cảnh báo trong game thật.
- **Tương phản (WCAG 2.2 AA)**: chữ chính `--cream` trên `--night-900` đạt `> 13:1`; chữ phụ `--cream-faint` đạt `≥ 5.5:1`.
- **Bàn phím & cảm ứng**: nút chuyển trạng thái có `min-height: 44px`, `aria-pressed`, và `:focus-visible` viền vàng `--gold-400`.
- **Giảm chuyển động**: hỗ trợ `@media (prefers-reduced-motion: reduce)` trên concept board và cài đặt `reduced_motion` trong game Godot.
- **Responsive (Concept Board)**: 2 cột (điện thoại + ghi chú bên phải) từ `> 900px`, tự gộp 1 cột ở `≤ 900px` (`375 / 768 / 1280` không tràn ngang).
