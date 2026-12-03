# Catalog 12.44

Sửa bảng tên clone bị tách xa nhân vật và Display Name bị tóc/phụ kiện che. Mẫu của game có sẵn SizeOffset theo chiều dọc; bản trước giữ giá trị này rồi cộng thêm một khoảng dịch khác. Bản này đặt lại điểm neo, gộp logo, cấp bậc/tên nhóm, chỉ số, danh hiệu và Display Name vào cùng một BillboardGui bám theo Head. Các dòng giữ kích thước theo mẫu game, có khoảng cách cố định và tự bỏ khoảng trống khi không có danh hiệu.

Tên dùng màu phe đã đối chiếu trong phiên game: Pirates đỏ nhạt, Marines xanh nhạt. Billboard không bị mesh tóc, phụ kiện hoặc ánh sáng làm che/đổi màu. Thông số vẫn là mô phỏng; avatar vẫn lấy theo username đã nhập.

Sửa đoạn tới ghế: clone đi tới và xoay theo ghế, nhún lên ghế rồi mới chuyển sang tư thế ngồi khi đã gần tâm ghế. Không co chân ngồi ngay khi còn cách ghế 3,5 stud. Đoạn cuối vẫn dài 1 giây và chỉ mở Trade sau khi hoàn tất. Tư thế các khớp được lấy từ nhân vật thật đang ngồi để phù hợp với dáng game.

Kiểm thử hồi quy xác nhận điểm neo chung, màu tên, tên không bị che, bỏ dòng danh hiệu trống và thời điểm chuyển sang ngồi. Kiểm thử trong game đo khoảng cách tới tâm ghế giảm từ 3,5 về 0 trước khi ngồi xong; đã quan sát bảng tên Marines/Pirates và Display Name trên clone. Clone vẫn rời ghế, đi lòng vòng và xóa được.

Các thay đổi chỉ áp dụng cho clone cục bộ. Chưa kiểm tra map khác, cảm ứng/tay cầm và rejoin sau khi tải bản này.
