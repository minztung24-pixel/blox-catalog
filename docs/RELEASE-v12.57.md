# Catalog 12.57 — bản phát hành

Sửa áo choàng sai hình dáng và cảm giác giật sau Apply avatar trong 12.56.

SantaCoat đặt xương dưới RootPart và nối hai mesh bằng Motor6D nội bộ. Xóa các motor này làm mesh mất liên kết với bộ xương dù vị trí part và Bone.Transform vẫn được đồng bộ. Bản copy nay giữ các khớp nội bộ, cập nhật C0/C1/Transform và chỉ cắt khớp trỏ ra ngoài bản copy. Tất cả part vẫn được neo và tắt va chạm. Đã kiểm tra hình áo trực tiếp trong client: áo giữ độ rủ và tay áo, thay vì dựng sát thân.

Loại CollectionService tag trên bản copy, gồm WeaponBack/Blade, để component gốc của game không điều khiển thêm bản sao. Giữ nguyên tag và bộ điều khiển của item thật.

Thân đã Apply giữ nguyên pose gốc và căn theo điểm thấp nhất của chân gốc khi đi/chạy. Việc ép chân xuống nền ở mọi bước trước đây tạo thêm độ nảy của thân. Combat preview có pose độc lập vẫn căn xuống nền; nhánh CloneMotion giữ cách căn cũ.

So sánh clip Kitsune người gốc trên rig tham chiếu cục bộ: khoảng dao động cao độ đầu tương đối với rig gốc giảm từ 0,43054 xuống 0,00171 stud khi đi và 2,21729 xuống 0,00122 stud khi chạy. Đây là phép đo clip trên rig thử, chưa phải kiểm tra di chuyển bàn phím kéo dài. M1 Magnet trước/sau Apply và M1 Kitsune không làm thay đổi cao độ nhân vật thật trong mẫu đo. SantaCoat copy giữ 24 bone, 2 khớp nội bộ; không còn tag điều khiển trên các item copy. Hai suite Luau thay đổi và chín test Python đã qua. Báo cáo: `data/revision57-check-2026-12-04.json`.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/minztung24-pixel/catalog/main/load.lua"))()
```

Phát hành trên nhánh `main`; loader hiện có tải bản 12.57. Chưa thử mọi avatar/trang bị hoặc địa hình dốc. Model riêng vẫn đọc từ file cục bộ và không đi kèm repository.
