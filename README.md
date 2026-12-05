# Catalog

Giao diện quản lý danh mục và xem trước hiển thị trên client.

## Chạy

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/minztung24-pixel/catalog/main/load.lua"))()
```

P hoặc Right Shift để ẩn/hiện cửa sổ. Tools quản lý các tiện ích. Trong Gift, bật ẩn người để ẩn danh sách Server; Global vẫn giữ kết quả tìm kiếm của hệ thống.

Các thay đổi về vật phẩm, ngoại hình, số dư và quà tặng là mô phỏng cục bộ. Chúng không cấp quyền sở hữu hay thực hiện giao dịch thật. Model riêng được đọc trên máy và không đi kèm repository.

## Phát triển

Sửa module trong `catalog/`, sau đó build:

```sh
python tools/build_catalog.py
python -m unittest discover -s tests -p 'test_*.py'
```

`client.lua` là bản chạy độc lập. `load.lua` luôn lấy bản mới nhất. Fruits, Fruit Skins physical và Permanent có nút Add/Equip riêng. Eat có animation và thông báo kích hoạt; Permanent xem trước dùng Mastery MAX. Bản 12.36 sửa lỗi model đang có bị báo No model khi Equip từ UI. Thêm Treasure Trade ở 12.37: dấu + hiện fruit đang có trong kho; đối phương điều khiển từ tab Trade. Bản 12.38 sửa nền ngoài, nhạc và viền theo nhạc; hiện danh sách fruit để Add vào offer trước khi Accept. Bản 12.39 tách Fruits/Skins, thêm Remove, đề xuất chỉ fruit thường, thông báo và bộ đếm lượt mô phỏng. Bản 12.40 đề xuất tổ hợp fruit thấp, thêm từng trái cách 0,75 giây, đồng bộ đồ mặc của bản sao và sửa body bạn 1/2. Bản 12.41 giữ Catalog hiện cạnh Trade, dùng đúng Display Name và thêm Clone Spawn chạy đến ghế đối diện rồi ngồi xuống trước khi mở Trade. Bản 12.42 mặc định giao diện gọn với nút Full/Mini và phím P; Cancel chỉ bỏ Ready, Hủy Trade riêng; clone đúng avatar, hiện thông tin và rời ghế sau khi trade xong. Bản 12.43 thêm đi lòng vòng sau trade, thông tin hai phe và chat cục bộ: mỗi trade thành công dùng đúng một dòng lưu theo thứ tự. Bản 12.44 sửa khoảng cách bảng tên, Display Name bị che và đoạn tới ghế/ngồi của clone. Bản 12.45 thêm Permanent/Premium vào Trade, tách quyền Permanent thật khỏi số lượng kho và giữ Tool/skill gốc. Chi tiết và giới hạn: [12.45](docs/RELEASE-v12.45.md).


Bản cục bộ 12.51 căn chân sau Apply và rig cáo Kitsune, gắn đuôi theo thân hiển thị và sửa camera physical Buddha/Kitsune. Mẫu tộc đã quét được giữ qua reload; chưa đủ model V4 của bảy tộc. Cách chạy, kiểm chứng và giới hạn: [12.51](docs/RELEASE-v12.51.md).

Bản cục bộ 12.52 thêm nút Skin cho Galaxy + Permanent Kitsune, ngoại hình Galaxy và M1/skill local; hotbar đổi đúng icon/tên skin. Cách dùng và kiểm chứng: [12.52](docs/RELEASE-v12.52.md).

Bản phát hành 12.53 sửa đúng icon đầu cáo Permanent Galaxy theo sprite khi trang bị, giữ riêng icon trái physical. [Chi tiết](docs/RELEASE-v12.53.md).

Bản 12.57 bổ sung preview Permanent Arcsteel Magnet, sửa V bay/đáp và chuyển động robot; sửa dáng, áo choàng, item và độ nảy thân sau Apply avatar. [Chi tiết và giới hạn](docs/RELEASE-v12.57.md).

Phiên bản GitHub hiện tại: **12.66**. Link `load.lua` ở trên tải bản này.

Bản 12.63 sửa tab Avatar trống khi có cấu hình cũ, đồng bộ thân/kiếm Dark Blade sau Apply khi đi, nhảy và lướt; chuẩn hóa kích thước sừng Draco. Bao gồm Dark Blade V1/V3, M1/Z/X, haki, lớp bọc và hai màu cánh Draco của các bản 12.58–12.62. [Kiểm chứng và giới hạn](docs/RELEASE-v12.63.md).

Bản 12.64 sửa Dark Blade và Kitsune sau Apply, chồng tộc, T/J/E/R; thêm Godhuman và Skull Guitar M1/skill local, nhận diện Tool thật và lưu model riêng. [Kiểm chứng và giới hạn](docs/RELEASE-v12.64.md).

Bản 12.65 kèm model Draco/Skull Guitar/Dark Blade dùng độc lập, sửa Khôi phục tộc, chọn lại vũ khí và Apply; Dark Blade preview mastery 50. [Kiểm chứng và giới hạn](docs/RELEASE-v12.65.md).

Bản 12.66 sửa Add/Hotbar Dark Blade và Skull Guitar trên tài khoản mới: tải model từ nút giao diện và bổ sung metadata Skull Guitar khi chưa stream. [Kiểm chứng và giới hạn](docs/RELEASE-v12.66.md).
