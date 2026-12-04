# Catalog 12.56 — bản cục bộ

Sửa ba lỗi xuất hiện sau Apply avatar: dáng Kitsune bị lệch/lún, item tách khỏi thân khi chạy, và Magnet M1 đẩy nhân vật thật lên cao.

Thân hiển thị giữ dịch chuyển và độ nghiêng của animation ở các chi, giữ dịch ngang của khớp thân, rồi căn bàn chân xuống nền. Không bỏ toàn bộ phần dịch chuyển như trước. Nhánh đánh/skill cũng dùng cùng quy tắc này.

Item game được chiếu lên các khớp của thân đã Apply bằng mô-đun Wearables sẵn có. Offset lấy từ chuỗi weld/motor thay vì hiệu vị trí thế giới có thể trễ một bước khi chạy. Ẩn bản gốc trong lúc chiếu và khôi phục khi bỏ Apply; ẩn cả item lẫn hiệu ứng của dạng người khi biến thành cáo. Các caller dùng cho clone giữ cách hoạt động cũ.

Magnet dùng trực tiếp thân đã Apply khi đánh ở dạng người, tránh dựng thêm một Humanoid vật lý chồng lên nhân vật thật. Các rig/proxy riêng dùng nhóm va chạm gốc của nhân vật (`Players` trong phiên đã thử), tắt state machine và có guard cho các part mới. Engine vẫn có thể khôi phục `CanCollide` ở torso; nhóm `Players` không tự va chạm nên bản sao không đẩy nhân vật thật. Bản sao dùng trong đoạn bay lên của V cũng theo quy tắc này và mở khóa các chi để phát animation.

Kiểm chứng: M1 Magnet trước/sau Apply giữ nguyên cao độ nhân vật thật; idle/walk/run Kitsune bám nền với sai số tối đa dưới 0,00002 stud, item bám khớp trong các mẫu đã đo; 23 part item dạng người được ẩn trong dạng cáo; V Magnet bay 100 stud, phát clip đáp đất và vị trí nhân vật thật thay đổi tối đa khoảng 0,00003 stud. Bốn suite Luau liên quan và chín test Python đã qua. Hai suite liên kết Permanent/skin cũng đã qua trong lượt kiểm tra này. Báo cáo: `data/revision56-check-2026-12-04.json`.

```lua
return assert(loadstring(readfile("catalog56.lua")))()
```

Chưa phát hành GitHub. Thử với một ngoại hình R15 trên nền phẳng và phát các clip đi/chạy trên rig hiển thị; chưa kiểm tra mọi ngoại hình, địa hình dốc hoặc di chuyển bàn phím kéo dài. Vẫn cần rig Arcsteel riêng đã lưu trong workspace cục bộ; không đóng gói model hay mã gốc của game.
