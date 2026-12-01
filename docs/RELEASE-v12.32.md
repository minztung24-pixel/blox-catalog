# Blox Catalog 12.32

## Tỷ lệ Apply Avatar

Dùng rig thực tế và sáu giá trị scale từ HumanoidDescription của nhân vật đang chơi Blox Fruits. Kích thước bổ sung được hiệu chỉnh theo HumanoidRootPart thay cho ép mọi model về cùng chiều cao. Đầu lớn, thân thấp và hình dáng đặc biệt của avatar vẫn giữ tỷ lệ riêng. Không thay Size, C0 hoặc C1 của nhân vật thật.

Đã kiểm tra Apply/khôi phục trong game với tài khoản đang chơi và username đang nhập: R15, sai lệch kích thước bộ phận tối đa bằng 0 trong phép kiểm tra, thân thật không bị sửa. Không dùng danh sách username cố định làm chuẩn.

## Control và Eagle

Control mới trong cache có ControlModel/ChargeModel, không có Idle nhúng. Chỉ bản sao thuộc catalog được nối với controller visual ControlRework.PhysicalFruit của game. Controller gốc chạy animation, đổi màu, charge và orbit; tự dọn khi Tool ra khỏi Workspace. Model Control cũ giữ đường chạy cũ.

Lỗi Eagle nằm ở cache: animation vẫn chạm marker EXPLODE nhưng EmitCount/EmitDelay đã bị xóa khi xuất model. Cache mới lưu hai thuộc tính số có giới hạn này trong metadata, cùng cơ chế lọc dữ liệu riêng hiện có. Cache phiên bản 1 cũ vẫn đọc được. Với đúng rig Eagle đã xác minh và đủ 12 emitter có texture tương ứng, các giá trị bị mất được khôi phục từ model nguồn; giá trị đã có được giữ nguyên.

Đã thử hai lần equip–cất–equip lại cho từng fruit: Control chuyển động 94/74 bone hoặc khớp, tạo một orbit và dọn hết khi cất; Eagle chuyển động 51/50 bone hoặc khớp, nhận EXPLODE và nối đủ 12 emitter. Các track dừng khi cất. Đây là kiểm tra runtime, chưa phải đối chiếu từng khung hình với fruit gốc.

## Các mục còn thiếu

- Dragon, Dragon (West), Tiger, Werewolf (Tiger), Ember Dragon West: các clip trong nguồn hiện có không tải được; chưa có clip thay thế đã xác minh cho đúng rig.
- Kitsune: clip hiện có chạy nhưng model nhập không có emitter; chưa tìm được bộ FX physical fruit tương ứng.
- Dough: clip hiện có chạy, có 6 emitter burst tắt, nhưng không có marker/timing phát FX đã xác minh. Không bật liên tục hoặc thêm timing đoán.
- Magnet/Dragon East và các skin thiếu model vẫn cần nguồn model đúng. Không tìm model Venom/Oni/Celestial theo yêu cầu trước đó.

Báo cáo 12.31 đã thử Control từ file nhập cũ. Phép kiểm tra 12.32 gắn FruitArchive như UI thực tế và sửa Control mới đang được ưu tiên trong cache.

## Xác minh và chạy

Chín bộ kiểm thử Luau trong Client Play và tám kiểm thử builder Python đã qua. Bao gồm hồi quy scale, giữ ngoại hình, guard bản sao, dọn/restart controller, marker FX, đọc cache cũ, lưu burst qua cold load và từ chối thuộc tính không được phép. Báo cáo đã lọc dữ liệu riêng: [revision32-check-2026-12-02.json](../data/revision32-check-2026-12-02.json).

```lua
loadstring(readfile("blox-catalog-sim-v12.32.lua"))()
```

Không đưa model riêng, tên tài khoản, source probe hoặc tệp trong .reference vào gói phát hành. Chưa kiểm tra lại bằng một lần rejoin thật.
