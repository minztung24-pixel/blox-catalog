# Catalog 12.31

## Hotbar và kích thước vũ khí

Che icon native dưới model thumbnail, giữ ẩn khi game đổi transparency hoặc dựng lại icon. OFF trả lại transparency gốc. Mỗi lần đổi mẫu chỉ giữ một Tool xem trước. Metadata hotbar dùng Tool thật đang có để tránh game tự cất mẫu của vũ khí chưa sở hữu. Chiều dài lớn nhất của model được chuẩn hóa về 6 studs thay cho giới hạn đường chéo 4,5; model nhỏ cũng được tăng kích thước.

## Chém và FX vũ khí

Bỏ chuyển động tự xoay C0 vai. Dùng clip attack/slash/swing trong nguồn nếu có; nếu thiếu thì dùng Animate.toolslash sẵn có. Clip mặc định này không phải hoạt ảnh riêng chính xác của từng vũ khí. Track được dùng lại, chặn bấm chồng và dọn khi cất/tắt. FX đã có trong model được giữ và phát theo luồng xem trước. Model không có FX vẫn được ghi là thiếu, không thêm hiệu ứng đoán.

## Gift

Ẩn dòng người chơi trước render thay cho kiểm tra mỗi 0,15 giây. Kiểm thử gồm dòng bị game bật lại, dòng mới, tìm kiếm Global, Store và tắt/khôi phục.

## Apply Avatar

Dùng toàn bộ model đầu/thân của username thay cho chỉ ghép mỹ phẩm lên thân cũ. Chuẩn hóa chiều cao của model hiển thị theo thân Catalog; giữ hình dáng, phụ kiện và đầu nguồn. Không đổi kích thước hay C0/C1 của thân thật. Đã kiểm tra luồng Apply trực tiếp; chưa đối chiếu hình ảnh mọi username đặc biệt.

## Fruit và skin

Đã chạy lại đúng 11 mục trong danh sách còn thiếu. Control có chuyển động (36 khớp/bone). Dragon/West, Tiger, Werewolf và Ember lỗi tải clip. Magnet/Dragon East không có file model tương ứng. Kitsune có chuyển động nhưng model không có emitter; Dough có chuyển động và 6 emitter tắt, chưa có timing gốc để nối đúng. Eagle có 12 emitter nối marker, vẫn cần đối chiếu hình ảnh với game gốc. Không tìm model Venom/Oni/Celestial và không thay đổi các fruit/skin đã được người dùng chấp nhận.

## Xác minh

15 mẫu vũ khí đã qua kiểm tra trực tiếp: đổi/equip, một Tool duy nhất, icon cũ bị che, track chém phát, C0 không bị sửa và OFF dọn Tool. Bốn bộ Luau Client Play và tám kiểm thử builder Python đã qua. Báo cáo tại [revision31-check-2026-12-01.json](../data/revision31-check-2026-12-01.json). Model/ảnh đại diện, tên người chơi và tệp riêng không được đưa vào bản phát hành.

Chạy bản cục bộ:

```lua
loadstring(readfile("blox-catalog-sim-v12.31.lua"))()
```

Đã công khai đúng gói 22 tệp sau khi người dùng xác nhận. GitHub main: 7f5b03bc0d00f17f15e44fc4ed185aa71ac71b65. Đã xác minh cây tệp, loader, đích autoexec và nội dung raw client khớp bản 12.31 đã kiểm tra. Chưa thử lại bằng một lần rejoin thật.
