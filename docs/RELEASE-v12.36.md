# Catalog 12.36

Sửa lỗi nhiều fruit có file model nhưng sau khi bấm Equip lại thành **No model**. Ở 12.35, thao tác UI gọi bộ nạp ngay trên luồng của callback. Luồng đó không có quyền dùng GetObjects/LoadLocalAsset, làm cả nguồn archive lẫn file local thất bại và bị đánh dấu không khả dụng.

Bộ nạp nay xử lý yêu cầu trên luồng riêng được tạo lúc Catalog khởi động. Cả archive và file local đi qua cùng đường này; archive vẫn được ưu tiên. Yêu cầu trùng ItemId tiếp tục báo đang nạp để tránh hai thao tác Equip tạo hai Tool. Đóng Catalog giải phóng người đang chờ và không nhận model đến muộn. Các kiểm tra ItemId, sai skin, cấu trúc và đường dẫn giữ nguyên.

Đã tái hiện trong game trên cùng các file, không nạp sẵn: với luồng gọi UI cấp 2, bản 12.35 không nạp được 48 nguồn đã có; bản sửa nạp được 48/48. Chín thao tác Equip qua callback UI đã giữ được model trên nhân vật: Control, Gas, Meme, Pain, Phoenix, Kitsune, Dough, Galaxy và Arcsteel Magnet. Control tiếp tục dùng mẫu archive mới có chữ ký rig f4d65a85:118, không quay về file cũ. Chi tiết đo hiện tại ở [báo cáo](../data/revision36-check-2026-12-02.json).

Không sửa hoặc xóa file model riêng. Không đổi cơ sở dữ liệu fruit/skin, các quan hệ skin, animation hoặc FX. Số 48 là các nguồn cấu trúc đã có được khôi phục khả năng nạp; không phải toàn bộ 81 mục đã đầy đủ model và hiệu ứng. Những nguồn thực sự thiếu và các giới hạn kỹ năng trong 12.35 vẫn còn.

Bảy bộ kiểm thử Client Play và tám kiểm thử builder Python đã qua, gồm luồng nạp riêng, chặn yêu cầu trùng, đóng giữa lúc nạp, archive, model không hợp lệ, import animation, nguồn preview và nguồn người chơi khác. Chưa kiểm tra bằng rejoin thật; thao tác UI được gọi qua callback kiểm soát, không dùng kết quả bấm chuột tự động làm bằng chứng.
