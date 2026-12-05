# Catalog 12.66

Sửa hai lỗi Add/Hotbar trên tài khoản chưa sở hữu Dark Blade hoặc Skull Guitar.

- Tải prefab cục bộ trong ngữ cảnh nhập model, sau đó khôi phục ngữ cảnh nút giao diện cả khi nhập thành công lẫn thất bại. Giữ kiểm tra không có script/remote và giới hạn số node.
- Skull Guitar dùng bảng COMBAT_DATA gốc đã capture khi tài khoản mới chưa stream bảng này: mastery Z 150 / X 300; cooldown Z 7 giây / X 9 giây. Bảng native hợp lệ vẫn được ưu tiên.
- Không đổi animation, tư thế, model, màu hay camera.

## Kiểm chứng

9 bộ kiểm thử Luau và 9 kiểm thử build Python đã qua. Regression test mô phỏng nút giao diện với identity 2, kiểm tra khôi phục khi nhập lỗi; đổi ngược bản sửa khiến test thất bại. Có test metadata vắng/rỗng và ưu tiên metadata native.

Trên tài khoản khác: tải cả ba model khi callback dùng identity 2 và khôi phục đúng identity; cầm/cất Dark Blade và Skull Guitar ba lần mỗi loại; M1/Z/X của cả hai, chuyển V3 và cầm lại đều qua, không có lỗi runtime. Kết quả: [revision66-check](../data/revision66-check-2026-12-05.json).

Chưa thử máy vật lý thứ hai hay đối chiếu animation từng khung hình. Đây là preview animation/VFX cục bộ.
