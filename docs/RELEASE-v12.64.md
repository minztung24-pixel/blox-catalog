# Catalog 12.64

Sửa dáng cầm Dark Blade sau Apply: vũ khí dùng rig animation riêng, không tranh pose với bộ retarget của avatar. Khi cất vũ khí, nó theo thân preview đang hoạt động; ẩn trong hình dạng cáo không có điểm đeo tương ứng. Giữ nguyên màu và texture gốc của model quấn băng, bao gồm băng trắng; không thêm màu nhuộm.

Apply avatar chỉ lấy ngoại hình Roblox. Đặc điểm tộc được loại khỏi mẫu avatar nguồn rồi chiếu lại từ trạng thái hiện tại, tránh vây Shark xuất hiện cùng Draco. Giữ hai màu cánh và cơ chế Khôi phục đã có.

M1 Kitsune mặc định gọi VFX theo nhịp gốc, phân biệt đang chạm đất và trên không. Nếu tạo rig khi bấm V thất bại, hoàn tác trạng thái và mở lại thao tác để thử lại. Galaxy giữ ngoại hình, đuôi và VFX hiện có.

Godhuman thêm preview M1 bốn nhịp, Z/X/C, X tap/giữ, hướng ngắm và hồi chiêu. Skull Guitar thêm model, tư thế cầm/đeo, M1/Z/X và hồi chiêu; giữ một bản model riêng qua WeaponArchive. Có Tool thật khớp vật phẩm thì tái sử dụng; khi không có Tool thật, preview vẫn chạy độc lập. Các model gun cũ được che cả trên thân gốc và bản Apply để tránh chồng.

Hàng context chỉ hiện T → J → E → R, ẩn Q và sửa cả hai nhãn phím của mẫu nút mobile. Chỉ thêm ô thiếu. J bật/tắt trạng thái HasBuso để lớp Haki gốc hoạt động; E mô phỏng Instinct bằng highlight và sắc độ; R dùng VFX Soru; T dùng RaceAura theo tộc, Draco có thêm hiệu ứng gầm. Khi xem tộc khác tộc thật, phím T chạy preview theo tộc được chọn. Khôi phục dọn hiệu ứng tộc riêng; đóng Catalog trả lại khả năng hiển thị Q ban đầu.

## Kiểm chứng

Xem kết quả trong [revision64-check](../data/revision64-check-2026-12-05.json): Dark Blade trước/sau Apply; Godhuman M1/Z/X/C và giữ X; Skull Guitar thật và preview khi Tool thật được cất riêng, chuyển lại Godhuman; lặp V Galaxy sau Apply; đổi màu/Khôi phục tộc; J/E/T/R. Fixture tài khoản mới kiểm tra thiếu ô, nhãn không còn số 2, ẩn Q và Add không trùng. Tám suite Luau và chín test build Python.

## Giới hạn

Đây là preview cục bộ. Chưa thử trên máy vật lý hoặc tài khoản mới thứ hai; phần tài khoản mới dùng fixture. Khi chưa tải moveset Godhuman, hồi chiêu dùng cấu hình preview, ưu tiên metadata native khi có. E không cấp né tránh Instinct thật. Khớp đeo Dark Blade dự phòng vẫn căn theo ảnh. Model riêng và mã native decompile không nằm trong gói công khai. Không khẳng định toàn bộ khoảng cách, sát thương hoặc hồi chiêu trùng server.
