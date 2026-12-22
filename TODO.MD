# TODO & Implement Plan: Rainhop / Ếch Qua Mưa (Concept 01)

## 1. Phạm vi, trạng thái và quyết định đã chốt (Design Lock)

- **Tham chiếu:** [Mô tả & Luật chơi](README.md) · [Thiết kế hình ảnh](DESIGN.md) · [Concept Board](mock-up.html) · [CI Workflow](.github/workflows/ci.yml).
- **Trạng thái hiện tại:** Đã chốt tài liệu, khởi tạo khung project **Godot `4.3.0-stable`** (`project.godot`, `export_presets.cfg`, `game_config.gd`, `game_state.gd`, `scenes/main.tscn`, `tests/run_core_tests.gd`) và GitHub Actions CI build Web PWA + Android Debug APK. Chỉ đánh dấu `[x]` sau khi kiểm chứng thực tế trên Godot / CI.
- **Thứ tự thực hiện:** `P0` (khung chơi được & toán học chuẩn) → `P1` (mỹ thuật, âm thanh, lưu trữ, Web PWA & QA) → `P2` (mở rộng sau khi kiểm chứng MVP).

| Hạng mục | Quyết định đã chốt cho MVP |
| --- | --- |
| **Engine & Renderer** | **Godot `4.3.0-stable`** (hỗ trợ Web single-thread chính thức), GDScript, renderer **Compatibility** (WebGL 2). |
| **Nền tảng ưu tiên** | **Web single-thread (`threads = false`) + PWA offline** trước; Android/iOS ở P2. |
| **Phép chiếu** | **2D nhìn ngang (side-view)**, di chuyển trái → phải (`+X`), trọng lực thẳng đứng (`+Y`). Lá sen gắn trên cuống vươn từ mặt nước ở nhiều độ cao. |
| **Viewport chuẩn** | Logic **`540 × 960`** (9:16), Stretch Mode = `canvas_items`, Aspect = `expand`, `physics_ticks_per_second = 60` (`dt = 1/60 s`). |
| **Thao tác & Dự báo** | Kéo ngược 1 ngón ở vùng dưới (hoặc ngoài HUD), khóa ngón đầu tiên, góc phóng kẹp `22°–80°`, dead-zone `18 px`. Chỉ vẽ **~30% đoạn đầu quỹ đạo** (~6 chấm mờ dần). |
| **Lá chìm & Biên** | Lá 0 **không chìm** tới khi nhảy rời đi. Từ Lá 1: timer khởi điểm **`3,0 s`** (biên cân bằng `2,5–3,5 s`), hủy kéo không reset timer. **Tie-breaker:** thả tay phóng đúng tick hết giờ → ưu tiên nhảy thoát thành công. |
| **Đom đóm & Đáp lá** | Nhánh lá xa có cụm đom đóm (**`+2`**); đáp giữa tâm lá bất kỳ (`≤ 28%` nửa chiều rộng) thưởng Perfect (**`+1`** lần đầu đáp lá đó); chạm mép (`80%–108%`) vẫn sống, không thưởng. |
| **Tính điểm** | Quãng đường `mét = max(0, (max_reached_x - start_x) / 100.0)` làm tròn 1 chữ số thập phân; nhảy lùi không tăng điểm. |
| **Font & Lưu trữ** | Bundle font `.ttf` tiếng Việt offline vào `res://assets/fonts/`. Lưu cục bộ `user://save_v1.json` (không tài khoản, không backend). |

---

## 2. Kiến trúc kỹ thuật tối thiểu (Godot 4)

### Cấu trúc thư mục đề xuất trong `rainhop/`

```text
rainhop/
├── project.godot              # Cấu hình Godot 4.3+ (Compatibility, 540x960, 60Hz)
├── export_presets.cfg         # Web single-thread + PWA (không commit keystore)
├── .gitignore                 # Bỏ qua .godot/, build/, *.tmp
├── scenes/
│   ├── main.tscn              # Điều phối GameState, vòng đời focus/pause, UI overlay
│   ├── world/
│   │   ├── game_world.tscn    # Camera2D, nền parallax, mặt nước, pool lá, ếch, preview
│   │   └── background.tscn    # Trời đêm, trăng, lau sậy, mưa nhẹ
│   ├── entities/
│   │   ├── frog.tscn          # Nhân vật ếch, 6 pose, phản hồi đáp/rơi
│   │   ├── lily_pad.tscn      # Cuống + lá, vùng đáp, timer chìm 3 giai đoạn, slot đom đóm
│   │   └── firefly_pickup.tscn# Cụm đom đóm (+2) trên lá xa
│   └── ui/
│       ├── hud.tscn           # Quãng đường (m), đom đóm lượt này, nút Mute, gợi ý Lá 0
│       ├── game_over.tscn     # Lý do thua, quãng đường/kỷ lục, đom đóm, nút Chơi lại 1 chạm
│       └── pause_toast.tscn   # Overlay nhẹ khi quay lại sau lúc mất focus
├── scripts/
│   ├── core/                  # Tầng logic thuần (RefCounted) — test được bằng headless
│   │   ├── game_config.gd     # Hằng số vật lý, kích thước lá, ngưỡng chìm, tỷ lệ thưởng
│   │   ├── ballistics.gd      # drag→velocity, tích phân cố định, preview, swept landing, can_reach
│   │   ├── level_generator.gd # Sinh đoạn đơn & phân nhánh gần/xa có seed, bảo đảm khả thi
│   │   └── save_manager.gd    # Đọc/ghi user://save_v1.json, validate & fallback an toàn
│   ├── world/                 # Script điều khiển GameWorld, CameraRig, Background
│   ├── entities/              # Script Frog, LilyPad, FireflyPickup
│   └── ui/                    # Script HUD, GameOver, PauseToast
├── assets/
│   ├── fonts/                 # Font .ttf tiếng Việt offline + LICENSE.txt
│   ├── textures/              # Sprite/SVG rasterized hoặc tài nguyên 2D + CREDITS.md
│   └── audio/                 # SFX ngắn + mưa nền loop + CREDITS.md
└── tests/
    └── run_core_tests.gd      # Script chạy `godot --headless --script` kiểm định logic lõi
```

### Máy trạng thái (State Machine)

- **`GameState`**: `READY` (ếch trên Lá 0, chưa chạy timer chìm) → `PLAYING` (đã rời Lá 0) ↔ `PAUSED` (mất focus / tạm dừng) → `GAME_OVER` → `READY` (chơi lại tức thì).
- **`FrogState`**:
  - `IDLE_ON_PAD` ↔ `AIMING` (chỉ chuyển vào `AIMING` khi đứng yên trên lá chưa chìm)
  - `AIMING` → `AIRBORNE` (khi thả tay với lực `≥ DRAG_MIN_PX`; khóa hoàn toàn input phóng mới)
  - `AIRBORNE` → `IDLE_ON_PAD` (khi swept landing cắt mặt trên 1 lá khi `vel.y > 0`) | `FALLING_WATER` (rơi qua `WATER_Y` → `GAME_OVER`)
  - `IDLE_ON_PAD` / `AIMING` → `SUNK` (timer lá về `0` và không có lệnh phóng ở cùng tick → `GAME_OVER`)

### Thông số vật lý khởi điểm (`scripts/core/game_config.gd`, hệ tọa độ `540 × 960`)

| Tham số | Giá trị khởi điểm | Ghi chú |
| --- | --- | --- |
| `FIXED_DT` | `1.0 / 60.0` s | Cố định trong `_physics_process`, dùng chung cho bay và preview |
| `GRAVITY` | `1550.0` px/s² | Gia tốc rơi thẳng đứng |
| `DRAG_MIN_PX` / `DRAG_MAX_PX` | `18.0` / `190.0` px | Kéo `< 18` hủy ngắm; kéo `> 190` kẹp về max |
| `LAUNCH_SPEED_MIN` / `MAX` | `360.0` / `980.0` px/s | Ánh xạ tuyến tính (hoặc nhẹ ease-out) từ khoảng kéo chuẩn hóa |
| `LAUNCH_ANGLE_MIN` / `MAX` | `22.0°` / `80.0°` | Tính từ trục `+X` hướng lên (`-Y` trong Godot 2D) |
| `PREVIEW_TICKS` / `DOT_STEP` | `22` ticks / mỗi `3–4` ticks | ~0,36 s đầu quỹ đạo (~6 chấm mờ dần) |
| `WATER_Y` | `760.0` px | `Y = 760..960` là vùng nước tối + vùng đặt ngón tay thoáng |
| `PAD_Y_MIN` / `PAD_Y_MAX` | `360.0` / `620.0` px | Biên độ cao đặt lá trên cuống sen |
| `PAD_W_START` / `SAFE` / `RISKY` | `148` / `120` / `80` px | Chiều rộng mặt đáp của Lá 0, lá gần an toàn, lá xa thưởng |
| `RATIO_PERFECT` / `NORMAL` / `EDGE` | `0.28` / `0.80` / `1.08` | Tỷ lệ tính từ tâm lá theo nửa chiều rộng `half_w` |
| `SINK_DURATION_BASE` | `3.0` s | Biên playtest `2,5–3,5 s`; ngưỡng cảnh báo `0.45` & `0.75` |
| `PIXELS_PER_METER` | `100.0` px/m | Quy đổi hiển thị quãng đường |

### Cấu trúc file lưu cục bộ (`user://save_v1.json`)

```json
{
  "version": 1,
  "best_distance_m": 0.0,
  "total_fireflies": 0,
  "best_run_fireflies": 0,
  "runs_played": 0,
  "settings": {
    "muted": false,
    "reduced_motion": false
  }
}
```

---

## 3. Lộ trình triển khai

### P0.1 — Khởi tạo project Godot & Khung kiến trúc

- [ ] Cài đặt và chốt chính xác 1 bản **Godot 4.3+ stable** cùng bộ Export Templates tương ứng; ghi số phiên bản cụ thể vào đây và vào `project.godot`.
- [ ] Tạo project độc lập trong `rainhop/` với renderer **Compatibility**, viewport `540 × 960`, Stretch Mode `canvas_items`, Aspect `expand`, `physics_ticks_per_second = 60`.
- [ ] Tạo cấu trúc thư mục (`scenes/`, `scripts/core/`, `assets/`, `tests/`) và `.gitignore` loại trừ `.godot/` cùng thư mục build export.
- [ ] Tạo `scripts/core/game_config.gd` chứa toàn bộ bảng thông số khởi điểm và `scenes/main.tscn` cài sẵn máy trạng thái `GameState` / `FrogState` (chặn chuyển trạng thái sai như phóng hai lần khi đang bay hoặc phóng sau khi thua).
- [ ] Cấu hình vùng an toàn (`DisplayServer.get_display_safe_area()` / margin cho Web mobile) để HUD trên cùng và vùng kéo phía dưới không bị tai thỏ hoặc thanh điều hướng che khuất.

**Đầu ra P0.1:** Project mở sạch không lỗi trên Godot, chạy ra màn hình dọc `540 × 960` có vùng nước, nền tạm và chuyển state cơ bản.

---

### P0.2 — Toán học quỹ đạo, Điều khiển 1 ngón & Một cú nhảy chơi được

- [ ] Cài `scripts/core/ballistics.gd` (thuần toán học, không phụ thuộc SceneTree):
  - `drag_to_velocity(drag_vec)` đảo ngược vector kéo, kẹp lực trong `[DRAG_MIN_PX, DRAG_MAX_PX]` và góc trong `[22°, 80°]`.
  - `step_point(pos, vel, dt)` dùng tích phân bước cố định (`FIXED_DT`) để cùng đầu vào cho cùng quỹ đạo ở mọi tốc độ khung hình (30 / 60 / 120 FPS).
  - `build_preview_points(origin, vel)` sinh ~6 điểm trong 30% đoạn đầu quỹ đạo.
  - `check_landing_segment(prev_pos, next_pos, pad_surface)` kiểm tra đoạn thẳng di chuyển từ trên xuống (`vel.y > 0`) cắt mặt đáp của lá để **không bao giờ xuyên lá** ở vận tốc tối đa.
  - `classify_landing(hit_x, pad_center_x, pad_half_w)` trả về `PERFECT` (`≤ 0.28`), `NORMAL` (`≤ 0.80`), `EDGE_SAVE` (`≤ 1.08`), hoặc `MISS`.
- [ ] Cài điều khiển kéo-thả cho cả chuột (desktop) và cảm ứng 1 ngón (mobile):
  - Khóa `finger_id` của chạm đầu tiên; bỏ qua hoàn toàn ngón tay thứ 2 trở đi.
  - Cho phép kéo ở toàn bộ vùng chơi phía dưới mà không cần chạm trúng ếch; thả tay khi kéo `< DRAG_MIN_PX` sẽ hủy ngắm.
  - Hủy thao tác kéo an toàn khi nhận sự kiện hủy touch hoặc cửa sổ mất focus — tuyệt đối không tự phóng ếch khi người chơi quay lại.
- [ ] Dựng `frog.tscn` và `lily_pad.tscn` bằng hình khối tạm (`Polygon2D` / `ColorRect`) cùng bộ vẽ đoạn dự báo ngắn từ `ballistics.gd`.
- [ ] Cài xử lý đáp cho cả 3 mức (`PERFECT`, `NORMAL`, `EDGE_SAVE` kéo nhẹ chân ếch vào mép lá mà không hút từ xa) và xử lý rơi qua `WATER_Y` chuyển sang `GAME_OVER`.
- [ ] Dựng nút **Chơi lại** tạm khởi tạo lại lượt mới trong 1 chạm, bảo đảm sạch hoàn toàn timer, vận tốc, điểm và trạng thái kéo của lượt cũ.

**Đầu ra P0.2:** Nhảy được từ lá này sang lá khác bằng chuột và cảm ứng, quỹ đạo khớp 100% với 6 chấm dự báo đầu, rơi xuống nước thua và chơi lại ngay lập tức.

---

### P0.3 — Lá chìm, Sinh đường phân nhánh & Camera

- [ ] Cài đồng hồ chìm trong `lily_pad.tscn`:
  - Lá 0 ở trạng thái `is_safe_start = true` (không chìm cho tới khi ếch nhảy đi).
  - Từ Lá 1, bắt đầu đếm `3,0 s` ngay khi đáp; kéo ngắm hoặc hủy kéo nhiều lần **không** reset timer.
  - Cài 3 mức tín hiệu trực quan (tạm bằng đổi độ cao/viền/màu trước khi làm art P1) ứng với các mốc `0%–45%`, `45%–75%`, `75%–100%`.
  - Cài **tie-breaker**: nếu lệnh thả phóng và mốc `timer <= 0` rơi vào cùng bước vật lý, ưu tiên cho ếch bật nhảy thoát.
- [ ] Cài `scripts/core/level_generator.gd` nhận `seed` cố định (phục vụ tái hiện lỗi & kiểm thử):
  - **Đoạn mở đầu (Lá 0 → 1 → 2)**: bản lá rộng, khoảng cách ngắn, độ cao êm, chưa phân nhánh để người mới làm quen.
  - **Đoạn thường**: biến thiên khoảng cách `ΔX` và độ cao `ΔY` trong vùng `Y ∈ [360, 620]`.
  - **Đoạn phân nhánh (xuất hiện có nhịp sau Lá 2)**: sinh cặp `(Lá gần/rộng ~120 px)` và `(Lá xa/nhỏ ~80 px + cụm đom đóm +2)` cùng nối mượt về nhịp lá kế tiếp phía sau.
  - **Bất biến khả thi (`can_reach`)**: mỗi bước sinh đều gọi `ballistics.gd` kiểm chứng lá gần nằm trong vùng lực thuận tay (`35%–80%` max speed) và lá xa khả thi trong (`65%–92%` max speed), không bao giờ sinh khoảng nhảy bất khả thi hoặc đom đóm đặt ngoài vùng đáp.
- [ ] Cài `Camera2D` bám mượt theo trục `X`, giữ chú ếch ở khoảng **22%–28% từ mép trái màn hình** để trước khi kéo ngắm người chơi luôn nhìn thấy **cả lá gần lẫn lá xa** phía trước.
- [ ] Thu hồi / tái sử dụng các lá và đom đóm đã trôi khỏi mép trái camera (`> 1,5×` chiều rộng màn hình) để số lượng Node luôn hằng số dù chơi dài.
- [ ] Cài hệ thống tính điểm & đom đóm:
  - Quãng đường `mét` cập nhật theo `max_reached_x` (chỉ tăng khi tiến xa hơn).
  - Đom đóm trên lá xa gắn cờ `collected` (chỉ nhặt 1 lần); mỗi lá gắn cờ `perfect_awarded` (chỉ thưởng `+1` lần đầu đáp đúng giữa tâm).

**Đầu ra P0.3:** Chơi được vòng lặp vô tận hoàn chỉnh bằng hình khối tạm với lá chìm, nhánh gần/xa, đom đóm `+2` + Perfect `+1`, camera nhìn trước rõ ràng.

---

### P0.4 — Kiểm thử tự động lõi (Headless Sanity Tests)

- [ ] Viết `tests/run_core_tests.gd` chạy qua CLI (`godot --headless --path rainhop --script tests/run_core_tests.gd`), tự động kiểm tra:
  - Tính xác định của `ballistics.gd` (cùng vector kéo → cùng điểm đáp và khớp đúng 6 điểm preview).
  - Swept landing check không bị xuyên lá ở vận tốc phóng tối đa `LAUNCH_SPEED_MAX`.
  - Phân loại chính xác biên `PERFECT` / `NORMAL` / `EDGE_SAVE` / `MISS`.
  - `level_generator.gd` sinh liên tiếp **1.000 bước** với 5 seed khác nhau: 100% bước có ít nhất 1 lá khả thi và 100% nhánh lá xa đều đạt được trong giới hạn lực.
  - Quy tắc chống cộng điểm khi nhảy lùi, chống nhận trùng Perfect/đom đóm và tie-breaker khi thả đúng frame hết giờ.

**Đầu ra P0.4:** Toàn bộ test lõi pass (exit code `0`) trước khi đầu tư thời gian vào mỹ thuật và âm thanh.

---

### P1.1 — Hình ảnh, Chuyển động & Phản hồi (theo `DESIGN.md`)

- [ ] Chọn và bundle font tiếng Việt offline có giấy phép mở (ví dụ **Be Vietnam Pro** / **Lora**) vào `assets/fonts/`; kiểm tra hiển thị chuẩn tất cả dấu tiếng Việt (*Ếch Qua Mưa, Quãng đường, Kỷ lục, Lá đã chìm, Chơi lại*).
- [ ] Dựng bối cảnh ao đêm xanh ngọc (`DESIGN.md` §2 & §5): nền trời đêm, trăng, sao, lau sậy parallax, vệt mưa thưa, mặt nước gợn sóng đáy màn hình và cuống sen vươn lên từ mặt nước; ghi rõ nguồn/bản quyền mọi tài nguyên vào `CREDITS.md`.
- [ ] Dựng hình ảnh lá sen rõ mặt trên (`--pad-100` highlight), phân biệt rõ bằng mắt giữa **lá rộng (cuống dày)** và **lá xa nhỏ (cuống mảnh + cụm đom đóm vàng lơ lửng)**.
- [ ] Làm 6 pose cho ếch (`idle`, `aim_crouch`, `jump_up`, `fall_down`, `edge_save`, `splash`), bảo đảm trong mọi trạng thái chỉ có đúng một nhân vật.
- [ ] Làm animation lá lún đàn hồi khi đáp và đủ 3 giai đoạn lá chìm trực tiếp trên lá (lún nước → nước tràn viền → rung + 2 vòng `#e8896b`), không dùng thanh progress bar UI.
- [ ] Làm hiệu ứng thưởng `PERFECT` (gợn sáng vàng + `+1` nổi gọn), nhặt đom đóm lá xa (`+2` + tia sáng nhẹ), và chạm mép (`EDGE_SAVE` nghiêng lá + giọt nước) mà không che tầm nhìn sang lá kế tiếp.
- [ ] Cài tùy chọn `reduced_motion`: tắt rung lá biên độ lớn/mưa dày trang trí nhưng vẫn giữ rõ độ lún, nước tràn và vòng màu cảnh báo `#e8896b`.

---

### P1.2 — Âm thanh, HUD & Vòng đời ứng dụng

- [ ] Thêm bộ SFX (`charge`, `jump`, `land_normal`, `land_perfect`, `land_edge`, `firefly_pickup`, `sink_warn`, `splash_lose`) và loop mưa đêm rất nhẹ; ghi rõ nguồn/quyền sử dụng.
- [ ] Thiết lập phát âm thanh an toàn cho Godot 4 Web single-thread (ưu tiên playback mode `Sample` cho SFX ngắn để tránh rè/trễ), tự mở khóa AudioContext sau tương tác đầu tiên và có nút tắt/bật âm trên HUD.
- [ ] Hoàn thiện `hud.tscn` trong safe area: quãng đường (`m`), đom đóm lượt hiện tại, nút Mute (`≥ 44×44 px`), hướng dẫn ngắn tại Lá 0 tự ẩn sau cú nhảy đầu tiên.
- [ ] Hoàn thiện `game_over.tscn`: nêu rõ nguyên nhân thất bại (*"Rơi xuống nước"* hoặc *"Lá đã chìm"*), quãng đường lượt này, kỷ lục cao nhất (đánh dấu nếu phá kỷ lục), đom đóm nhặt được + tổng tích lũy, và nút **Chơi lại** 1 chạm.
- [ ] Xử lý mất focus / ẩn tab (`NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_APPLICATION_PAUSED`): tạm dừng ngay vật lý và timer lá chìm; khi quay lại hiện nút **Tiếp tục** nhỏ để người chơi không bị chết oan do thời gian chạy nền.

---

### P1.3 — Lưu cục bộ (`user://`) & Xuất bản Web Single-Thread + PWA

- [ ] Hoàn thiện `scripts/core/save_manager.gd`: đọc/ghi `user://save_v1.json` (kỷ lục, tổng đom đóm, cài đặt `muted` & `reduced_motion`); dùng mặc định sạch khi file chưa có hoặc JSON hỏng.
- [ ] Xử lý trường hợp trình duyệt chặn lưu trữ (ví dụ chế độ ẩn danh / chặn IndexedDB): không crash, vẫn cho chơi bình thường và hiện ghi chú nhỏ *"Không lưu được kỷ lục trên trình duyệt này"*.
- [ ] Cấu hình Export Preset **Web**: Compatibility renderer, **Thread Support = Off (single-thread)**, không yêu cầu tài nguyên ngoài/tài khoản/backend.
- [ ] Bật và cấu hình **PWA / Offline cache** trong preset Web (icon, tên ứng dụng, manifest, cache đủ `.wasm`, `.pck`, `.js`, font, âm thanh).
- [ ] Kiểm thử bản export qua **web server thật** (local server / HTTPS trên điện thoại), không nghiệm thu bằng mở trực tiếp `file://`.
- [ ] Ghi rõ trong phần giới thiệu / cài đặt rằng dữ liệu bản Web có thể bị mất nếu người dùng xóa dữ liệu trình duyệt hoặc trình duyệt tự dọn bộ nhớ trang.

---

### P1.4 — QA & Tiêu chí hoàn thành MVP

- [ ] Chạy kiểm thử tự động `tests/run_core_tests.gd` lần cuối: 100% pass.
- [ ] Chơi trọn vòng *Lá 0 → ngắm → bay → đáp (Perfect / thường / mép) → nhánh gần/xa → thua (rơi nước & lá chìm) → chơi lại* trên cả desktop (chuột) và điện thoại thật (cảm ứng dọc).
- [ ] Kiểm tra toàn bộ edge cases: kéo dưới dead-zone, lực max, góc biên `22°/80°`, chạm mép sát biên, lá chìm khi đang giữ kéo, thả tay đúng tick hết giờ, đa điểm chạm, hủy touch, mất focus và đổi kích thước cửa sổ.
- [ ] Kiểm tra tiến trình & chống lỗi: đom đóm lá xa chỉ cộng `+2` một lần, đáp lại lá cũ không cộng thêm mét hay `+1` Perfect, camera luôn thấy trước 2 nhánh trên các tỷ lệ màn hình dọc phổ biến (16:9, 19.5:9, 20:9).
- [ ] Kiểm tra lưu trữ & offline: đóng/mở lại tab xác nhận giữ nguyên kỷ lục + tổng đom đóm + cài đặt; tải lần đầu online rồi ngắt mạng tải lại bản PWA vẫn chạy đủ âm thanh/font; thử Private Mode khi chặn lưu.
- [ ] **Soak test ≥ 10 phút** liên tục trên thiết bị mục tiêu: đo FPS (mục tiêu ổn định ~60 FPS), bộ nhớ và tổng số Node trong SceneTree — bảo đảm không tăng tích lũy sau hàng chục lượt chơi lại.
- [ ] **Playtest với ít nhất 3 người mới**: họ giải thích được ngay lý do rơi (căn lực sai hay đứng lâu), tự bấm chơi lại không cần hướng dẫn và có chủ động thử nhảy sang nhánh lá xa ăn đom đóm.

**MVP đạt khi:** vòng chơi 1 ngón tay 2D side-view ổn định và dễ học, lá chìm báo trước trực quan ngay trên lá, nhánh an toàn/phần thưởng và vùng đáp Perfect tạo quyết định rõ ràng, lưu cục bộ hoạt động tin cậy và bản Web PWA đã được chơi thử trên điện thoại thật.

---

### P2 — Mở rộng sau khi MVP đã được kiểm chứng

- [ ] Thêm tủ ngoại hình ếch (màu da, hoa văn, phụ kiện nhỏ) mở bằng tổng đom đóm tích lũy; lưu cục bộ, tuyệt đối không cộng chỉ số nhảy hay thời gian đứng.
- [ ] Thêm 2 vùng cảnh quan chuyển mượt theo mốc quãng đường: **Rừng đom đóm** và **Hồ sương** (chỉ đổi mỹ thuật/âm thanh nền, giữ nguyên vật lý).
- [ ] Export **Android** (APK/AAB) và **iOS** (Xcode); kiểm tra safe area, vòng đời app background/resume, âm thanh hệ thống và lưu dữ liệu trên thiết bị thật.

**Không thuộc MVP:** cửa hàng nạp tiền, nhiệm vụ ngày, nhiều loại lá phức tạp, gió, kỹ năng chủ động giữa không trung, tài khoản, bảng xếp hạng online và engine dùng chung cho cả bốn game.
