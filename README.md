# Ếch Qua Mưa — Rainhop (Concept 01)

> Kéo nhẹ, nhảy xa. Đừng để chiếc lá chìm dưới chân.

## 1. Ý tưởng cốt lõi

Một chú ếch nhỏ nhảy qua những chiếc lá sen mọc nhô lên giữa khu vườn ngập mưa ban đêm. Người chơi đi xa nhất có thể, chọn giữa đường gần an toàn và đường xa có đom đóm, trước khi chiếc lá đang đứng chìm hẳn xuống nước.

## 2. Không gian chơi và phép chiếu (Đã chốt)

- **Phép chiếu 2D nhìn ngang (side-view, màn hình dọc 9:16)** theo tinh thần điều khiển của Mossy Panda.
- **Trục di chuyển**: tiến từ **trái sang phải** (trục `X`), trọng lực tác động thẳng đứng (trục `Y`).
- **Địa hình lá**: các chiếc lá sen / đài sen mọc trên cuống ở nhiều **khoảng cách và độ cao khác nhau** nhô lên khỏi mặt nước. Mặt nước ở phần đáy màn hình là giới hạn thất bại.
- **Lý do chốt 2D thuần**: người chơi đọc khoảng cách ngang và chênh lệch độ cao một cách chính xác tuyệt đối, không bị sai lệch cảm giác do phối cảnh 3/4 như trên concept board minh họa.

## 3. Cách chơi (1 ngón tay)

- Chạm và kéo ở **vùng phía dưới màn hình** (hoặc bất kỳ đâu ngoài nút HUD) để ngắm — không cần chạm trúng nhân vật.
- **Hướng nhảy ngược hướng kéo**: kéo xuống-trái để bật lên-phải. Kéo dài hơn tạo vận tốc lớn hơn trong giới hạn `[V_min, V_max]`.
- **Góc phóng hợp lệ**: kẹp mượt trong khoảng lên-phải (`22°–80°`) để tránh vô tình bắn ngược hoặc cắm thẳng xuống nước.
- **Ngưỡng hủy (dead-zone)**: chạm quá ngắn hoặc kéo nhỏ hơn ngưỡng tối thiểu rồi thả sẽ hủy ngắm, không phóng nhân vật.
- **Đa chạm và gián đoạn**: khóa theo ngón tay đầu tiên (bỏ qua ngón thứ 2); mất focus hoặc bị hệ điều hành hủy touch sẽ hủy kéo an toàn, không tự bật.
- **Đoạn dự báo ngắn**: chỉ vẽ **~30% đoạn đầu quỹ đạo** (khoảng 6 chấm mờ dần) từ cùng phép tính vật lý cố định của cú nhảy thật — không vẽ hết tới điểm đáp để giữ giá trị căn lực bằng tay.
- **Không điều khiển giữa không trung**: sau khi thả tay, ếch bay hoàn toàn theo quỹ đạo parabol tới khi đáp hoặc rơi xuống nước.

## 4. Áp lực lá chìm và luật thất bại

- **Lá xuất phát (Lá 0)**: **không chìm** cho đến khi người chơi nhảy rời đi lần đầu, giúp người mới có đủ thời gian đọc gợi ý thao tác mà không thua oan.
- **Từ Lá 1 trở đi**: đồng hồ chìm bắt đầu ngay lúc ếch đáp xuống. Kéo lại hoặc hủy ngắm **không** đặt lại thời gian đứng.
- **Thời gian đứng khởi điểm**: **3,0 giây** (khoảng thử nghiệm cân bằng `2,5–3,5 giây` qua playtest). Về sau ở quãng đường xa có thể rút ngắn rất nhẹ nhưng không thấp hơn ngưỡng công bằng `2,2 giây`.
- **3 giai đoạn cảnh báo trực tiếp trên lá** (không dùng thanh đếm giờ UI):
  1. **0%–45%**: lá lún đàn hồi nhẹ khi đáp rồi hồi lại, tạo vòng gợn nước dịu.
  2. **45%–75%**: cuống và mặt lá hạ thấp dần sát mặt nước, viền nước tràn lên mép lá, gợn sóng nhanh hơn.
  3. **75%–100%**: lá rung nhẹ, vòng cảnh báo màu cam san hô (`#e8896b`) mở rộng quanh lá kèm âm thanh cảnh báo dồn nhịp.
- **Điều kiện thất bại**:
  - Ếch nhảy hụt và rơi chạm mặt nước.
  - Lá đang đứng chìm hoàn toàn trước khi ếch rời lá.
- **Quy tắc xử lý đồng thời (Tie-breaker)**: nếu người chơi thả tay phóng đúng bước vật lý mà đồng hồ chìm vừa chạm `0`, hệ thống **ưu tiên cho nhảy thoát thành công** để tạo cảm giác công bằng.

## 5. Điểm khác biệt: Nhánh lựa chọn & Độ chính xác khi đáp

### Nhánh Gần/An toàn vs Xa/Phần thưởng

Sau đoạn mở đầu đơn giản, ở nhiều nhịp chơi màn hình sẽ hiển thị đồng thời **2 chiếc lá khả thi** trước mặt:

| Đường đi | Đặc điểm lá | Lợi ích | Đánh đổi |
| --- | --- | --- | --- |
| **Lá gần, rộng** | Bản lá rộng (~120 px), khoảng cách vừa | Dễ đáp, ít rủi ro | Tiến độ chậm hơn, không có đom đóm nhặt sẵn |
| **Lá xa, nhỏ** | Bản lá hẹp (~80 px), khoảng cách xa hơn | Nhảy vọt quãng đường nhanh hơn + **nhặt cụm đom đóm (+2)** | Cần căn lực và góc chính xác hơn |

Không có nút chọn đường: **hướng và lực kéo chính là lựa chọn**. Nếu chọn nhảy thẳng sang lá xa, tuyến đường tự động tiếp nối từ lá xa và quãng đường cộng theo đúng vị trí thực tế đạt được.

### Ba vùng đáp trên mặt lá

| Vùng đáp | Khoảng cách từ tâm lá | Kết quả |
| --- | --- | --- |
| **Đáp giữa (Perfect)** | `≤ 28%` nửa chiều rộng lá | **+1 đom đóm thưởng** (lần đầu đáp lên lá đó) + gợn sáng vàng + âm thanh trong |
| **Đáp thường** | `28% – 80%` nửa chiều rộng lá | Đáp an toàn bình thường |
| **Chạm mép (Edge Save)** | `80% – 108%` nửa chiều rộng lá | Vẫn sống (ếch bám mép và kéo nhẹ vào lá, không hút từ xa); lá nghiêng mạnh hơn, không thưởng đom đóm |

- Đom đóm trên lá xa chỉ thu tối đa 1 lần mỗi vật phẩm; thưởng Perfect chỉ cộng **1 lần cho mỗi chiếc lá** (không cho nhảy lùi/đáp lại lá cũ để cày vô hạn).

## 6. Vòng lặp chơi, tính điểm và tiến trình

**Vòng lặp:** Đáp lên lá → đọc khoảng cách, độ cao và chọn nhánh gần/xa → kéo ngắm trong khi lá bắt đầu chìm → thả để bay → đáp (Perfect / thường / mép) hoặc rơi → tiếp tục hoặc chơi lại bằng 1 chạm.

- **Kỷ lục chính**: quãng đường xa nhất (`mét`, hiển thị 1 chữ số thập phân, ví dụ `12,4 m`), tính từ tâm Lá 0 đến tọa độ `X` xa nhất đạt được (`100 px = 1,0 m`). Nhảy lùi không làm tăng điểm.
- **Đom đóm tích lũy**: tổng từ đom đóm trên lá xa (`+2`) và thưởng đáp giữa Perfect (`+1`), lưu cục bộ để mở khóa ngoại hình ở giai đoạn P2 (màu ếch, hoa văn, phụ kiện nhỏ).
- **Nguyên tắc công bằng**: **không** bán nâng cấp lực nhảy hay thời gian chìm; vật lý luôn ổn định để kỹ năng thực sự có ý nghĩa.
- **Cảnh quan mở rộng (P2)**: Ao vườn mưa (MVP) → Rừng đom đóm → Hồ sương (đổi không khí hình ảnh, giữ nguyên luật chơi).

## 7. Cảm xúc, hình ảnh và âm thanh

- **Không khí**: êm dịu, đáng yêu, thoáng chút hồi hộp khi nước sát chân. Nền ao đêm xanh ngọc ít chi tiết; lá sáng hơn nền; chú ếch dễ đọc hình khối ở màn hình nhỏ; đom đóm vàng là điểm nhấn phần thưởng.
- **Chuyển động trọng tâm**: khi đáp, lá lún xuống rồi hồi nhẹ để tạo cảm giác trọng lượng; ếch có pose riêng cho ngồi nghỉ, nén người lấy đà, bật lên, rơi xuống, bám mép và rơi nước.
- **Âm thanh ưu tiên**: tiếng mưa đêm rất nhẹ (nền), tiếng căng lực lấy đà, tiếng bật, tiếng đáp thường, tiếng đáp Perfect, tiếng bám mép, tiếng nước tràn/cảnh báo chìm, tiếng nhặt đom đóm và tiếng rơi xuống nước.

## 8. Nguyên tắc trải nghiệm và giới hạn lưu trữ

- Màn hình dọc, chơi bằng một ngón tay, nút **Chơi lại** xuất hiện ngay khi thua (≤ 1 chạm, không qua menu nhiều lớp).
- 100% offline sau khi tải; không tài khoản, không đăng nhập, không backend, không tải tài nguyên từ bên thứ ba.
- Kỷ lục, tổng đom đóm và cài đặt lưu cục bộ trên thiết bị (`user://`). Trên bản Web, dữ liệu nằm trong bộ nhớ trình duyệt (IndexedDB) nên có thể bị mất nếu người dùng xóa dữ liệu trang web hoặc bị Safari tự dọn sau thời gian dài không mở.

## 9. Phạm vi bản đầu tiên (MVP) vs Sau MVP

### Thuộc MVP (P0 + P1)
- Một nhân vật ếch, một bối cảnh *Ao vườn mưa*, góc nhìn 2D side-view.
- Cơ chế kéo-thả 1 ngón, đoạn dự báo ngắn, lá chìm 3 giai đoạn có cảnh báo rõ.
- Sinh tuyến đường có độ cao/khoảng cách thay đổi, luôn kiểm chứng khả thi, có các đoạn phân nhánh gần-rộng / xa-nhỏ có đom đóm (`+2`).
- Ba vùng đáp (Perfect `+1 đom đóm`, thường, chạm mép) và màn hình kết quả nêu rõ nguyên nhân thua (*Rơi xuống nước* / *Lá đã chìm*).
- Lưu cục bộ kỷ lục + tổng đom đóm + cài đặt âm thanh/giảm chuyển động; xuất bản **Web single-thread (Compatibility) + PWA offline**.

### Sau MVP (P2)
- Tủ ngoại hình ếch (màu sắc, hoa văn, phụ kiện) mở bằng đom đóm tích lũy.
- Cảnh quan *Rừng đom đóm* và *Hồ sương*.
- Export Android và iOS, kiểm thử trên thiết bị thật.

### Không thuộc dự án MVP
- Cửa hàng nạp tiền, nhiệm vụ ngày, nhiều loại lá phức tạp, gió, kỹ năng chủ động giữa không trung, tài khoản, bảng xếp hạng online và engine dùng chung cho cả bốn game.

## 10. Điều cần kiểm chứng qua playtest

1. Sau khi thua, người chơi có hiểu ngay mình sai do căn lực/góc hay do đứng quá lâu và muốn bấm chơi lại ngay không?
2. Nhánh lá xa có đom đóm (`+2`) kết hợp thưởng đáp giữa (`+1`) có thực sự tạo hứng thú mạo hiểm ở lượt chơi thứ 2–3 trở đi không?
3. Nhịp thời gian chìm `3,0 giây` có đủ thoải mái để đọc 2 nhánh nhưng vẫn tạo áp lực rõ ràng không?
