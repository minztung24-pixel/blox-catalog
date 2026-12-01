# Catalog 12.30 — đã phát hành

- Gộp Avatar, Vũ khí, Hiệu ứng và Bản sao vào cửa sổ Catalog. T ẩn/hiện cùng cửa sổ.
- Ẩn dòng người chơi trong Gift Server, giữ Store into Inventory; đã quan sát riêng Global còn Store và dòng tìm kiếm.
- Apply Avatar giữ thân, khớp và ID clip Animate của Catalog.
- Vũ khí có ON/OFF, ảnh model riêng ở hotbar, thu nhỏ theo tay và chém luân phiên bằng khớp vai. Bỏ Dragon Talon/Rengoku khỏi hai hàng đầu. Sửa Cannon và lỗi quét lại gây hết giờ khi Equip.
- Lưu model vũ khí đã lọc trên máy, kiểm tra import và có bản dự phòng chỉ mục. Không đưa model hay báo cáo riêng của người chơi lên GitHub.
- Bomb/Eagle phát particle theo mốc EXPLODE, số lượng và độ trễ gốc. Control đã ghi nhận chuyển động bằng loader thực tế.

Đã qua 9 bộ kiểm tra Client Play, 8 kiểm tra Python, 2 phép kiểm tra làm sai có chủ đích, kiểm tra Apply Avatar và 4 model vũ khí trực tiếp. Báo cáo đã lọc: [revision30-check-2026-12-01.json](../data/revision30-check-2026-12-01.json).

Chưa khôi phục model Magnet/Dragon East và các skin còn thiếu. Dragon/West/Tiger/Werewolf/Ember vẫn không tải được clip chuyển động. Các FX còn lại trong danh sách cũng chưa hoàn tất. Không tuyên bố đã có toàn bộ dáng cầm/cất vũ khí, wardrobe hay phụ kiện kỹ năng chuẩn game.

Các tệp phát hành: 9 module Catalog, builder, 4 tệp kiểm tra, 2 chương trình kiểm tra trực tiếp, 2 báo cáo dữ liệu đã lọc, 3 tệp tài liệu (README lấy từ docs/GITHUB.md), client.lua và 2 bản dist — tổng cộng 24 tệp. Tài liệu này chỉ phục vụ duyệt bản cục bộ.

Người dùng đã xác nhận công khai và cho phép cập nhật bình thường. GitHub main đã lên 12.30 tại cbe366c4d89a7d9d0a18b9364de09eed87fdd30f. Đã đọc lại đủ 24 tệp ở commit trước khi cập nhật main, sau đó xác nhận main và URL raw client khớp bản cục bộ. load.lua và autoexec vẫn trỏ main/client.lua nên lấy bản mới; chưa thử lại bằng một lần rejoin thật.

Chạy bản cục bộ trong Potassium:

```lua
loadstring(readfile("blox-catalog-sim-v12.30.lua"))()
```
