# Catalog 12.60 — bản cục bộ

Cất Dark Blade dùng model bọc và animation Unequip gốc. Đã bỏ toàn bộ mẫu vị trí Shark Saw; căn riêng theo ảnh Dark Blade được cung cấp, đổi chiều mặt cong của lưỡi để nhìn từ trước có cán sau vai trái màn hình và mũi bọc xuống hông phải. Đã đối chiếu trực tiếp từ cả trước và sau. Tư thế rút kiếm và bộ đồng bộ haki theo tay của 12.59 được giữ. Khi khớp Dark Blade thật đã tải, nó vẫn được ưu tiên.

M1 dùng lực đẩy BodyMover gốc trên thân thật, camera theo nhân vật và không còn proxy phải trở lại vị trí cũ. Lần thử đầu bị một BodyPosition giữ thân tại chỗ; sau khi người dùng tắt script giữ vị trí, combo thứ tư dịch chuyển khoảng 12,25 stud lúc đẩy và giữ vị trí sau đó (tổng khoảng 26,78 stud). Không tự xóa cơ chế giữ vị trí của script khác.

Z đặt vùng chém phía trước tối đa 28 stud, giới hạn bởi vật cản. X chốt đường thẳng theo hướng ngắm với tầm tối đa 180 stud, hoặc 300 khi giữ V3; dùng payload và hiệu ứng Yoru2 gốc. Lần đo đường X xác nhận phần chém chính thẳng, sai số ngang tối đa khoảng 0,00012 stud. M1 bật đúng Trail/TrailTop của prefab thay vì hiệu ứng kiếm khác.

Kiểm chứng: bảy suite Luau và chín test build Python qua; client thử M1/Z/X trên thân gốc, sau Apply và V3 không báo lỗi. Kiếm thật khác được che khi preview; lớp bọc và icon Slayer gốc còn đúng. Bằng chứng: data/revision60-check-2026-12-05.json.

Giới hạn: client chưa tải dummy khớp đeo Dark Blade thật, nên vị trí đeo là căn theo ảnh, chưa thể khẳng định trùng offset gốc tuyệt đối. Chưa thử mọi avatar. Đây là preview local, không gửi lệnh gây sát thương. Chưa đăng GitHub; bản công khai vẫn 12.57. Model riêng và mã decompile không được đóng gói.
