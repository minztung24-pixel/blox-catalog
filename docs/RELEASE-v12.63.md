# Catalog 12.63

Tab Avatar luôn mở đủ nội dung khi nhúng trong Catalog, kể cả cấu hình cũ đã lưu collapsed=true. Cửa sổ Visualizer độc lập vẫn thu gọn bình thường. Loader gắn phiên bản vào URL client để giảm khả năng tải lại bản cũ từ bộ nhớ đệm.

Dark Blade cập nhật khung combat, thân Apply rồi mới gắn kiếm ở cuối lượt render. Cách này loại độ trễ của cả thân hiển thị khi đi, nhảy và lướt; giữ nguyên các clip và vị trí cầm/đeo đã có. Callback được gỡ khi detach hoặc attach lỗi.

Sừng Draco lưu tỉ lệ nhân vật nguồn, đổi kích thước cùng vị trí attachment theo nhân vật nhận, và dùng HatAttachment của đầu nhận. Quét mẫu mới chỉ thay đúng thành phần cùng tên, giữ mẫu cánh đã lưu khi nguồn mới chỉ có sừng. Hai màu cánh dùng palette gốc; Khôi phục và Gỡ phần đã thêm giữ model thật và trả lại trạng thái gốc.

Bản này gồm các thay đổi Dark Blade V1/V3, M1/Z/X, haki và lớp bọc từ 12.58–12.61, cùng sửa chồng cánh và hai màu Draco của 12.62. Các ghi chú bản cục bộ trước đây là lịch sử kiểm chứng; chúng được gộp trong 12.63.

## Kiểm chứng

- Tab Avatar: cấu hình mới và cấu hình cũ thu gọn đều có đủ năm tab, năm trang và ô username; cửa sổ độc lập vẫn thu gọn được. Chạy bằng filesystem giả trong bộ nhớ.
- Đi, nhảy và lướt ở bốn trạng thái: thân gốc/Apply, cầm/cất kiếm. Sai lệch kiếm so với điểm gắn bằng 0 trong lượt đo; độ trễ ngang thân Apply bằng 0, thân gốc dưới 0,003 stud.
- Sừng: kích thước khớp tỉ lệ mẫu native trước/sau Apply; attachment khớp đầu, bản sao Apply giữ kích thước.
- Đổi Black/Green sáu lần sau Apply: đúng một bộ cánh nhìn thấy. Khôi phục và Gỡ phần đã thêm trả tộc/thân gốc, không còn visual hoặc trạng thái che của preview.
- Bảy suite Luau và chín test build Python qua. Bằng chứng: [revision63-check](../data/revision63-check-2026-12-05.json).

## Giới hạn

Chưa thử trên máy vật lý thứ hai hoặc qua respawn/chuyển server. Mẫu sừng cũ thiếu RaceScale giữ kích thước cũ cho tới khi quét được Draco native. Model riêng và mã decompile không được đóng gói. Khớp đeo Dark Blade dự phòng vẫn căn theo ảnh vì chưa có dummy gốc; chưa xác nhận mọi khoảng cách/hồi chiêu trùng moveset server. Đây là animation/VFX cục bộ, không cấp vật phẩm hay gây sát thương thật.
