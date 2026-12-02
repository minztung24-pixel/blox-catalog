# Catalog 12.34

Permanent có hai nút riêng: **+ Add** tăng số lượng và **Equip** trang bị. Add không tự chuyển thành Equip sau bản đầu tiên, kể cả mục chỉ có biểu tượng trên hotbar. Ba nút View/Equip/Add chia đều theo chiều rộng thẻ.

Eat trên fruit cục bộ chuyển đúng một bản sang Permanent của fruit gốc, trang bị phần xem trước và hiển thị Mastery theo mốc kỹ năng cao nhất trong dữ liệu native. Galaxy/Empyrean liên kết với Kitsune; Werewolf với Tiger; Arcsteel với Magnet; Fiend với Yeti; Ember với Dragon (West); Starlight với Gravity. Thiếu quan hệ hoặc dữ liệu kỹ năng thì báo lỗi. Thao tác thất bại khôi phục số lượng; Add/Clear/Undo/All Shop không đổi các dòng đang Eat. Callback Unequip không ghi lại số lượng cũ trong lúc Eat. Đây là mô phỏng trên client, không cấp quyền sở hữu hoặc kỹ năng thật trên server.

Đã xác minh bằng callback của giao diện đang chạy: Mammoth Permanent Add 1 → 2 → 3, Equip riêng; Eat một fruit thành bản Permanent thứ 4, bảng Mastery 300 có Z/X/C/V/F. Phép thử nạp sẵn model và dùng bộ chọn Eat có kiểm soát để gọi đúng callback Catalog; chưa thử bấm menu Eat native hoặc rejoin thật. Bố cục đã kiểm tra ở chiều rộng panel 520 và 220 pixel.

## Model, chuyển động và FX

Control được người dùng xác nhận đúng model; giữ nguồn đó. Lượt đo chuyển động hiện tại ghi nhận 94 bone/khớp thay đổi pose. Không dùng kết quả này để khẳng định mọi FX đã đủ.

Kiểm kê đủ 81 fruit/skin physical: 48 nguồn nạp được cấu trúc, 30 thiếu nguồn khớp hoặc bị từ chối, 3 mục bỏ qua theo yêu cầu (Venom, Oni, Celestial). Con số 48 không xác nhận tất cả hình ảnh, mesh hoặc FX đã đúng. Archive được ưu tiên như UI thực tế.

- Dragon, Dragon (West), Tiger, Werewolf (Tiger), Ember Dragon West: clip nguồn vẫn lỗi preload, không có chuyển động trong phép đo hiện tại.
- Kitsune: có chuyển động, nguồn model không có emitter. Dough: có chuyển động và 6 emitter burst nhưng chưa xác minh thời điểm phát. Eagle: có chuyển động, nối 12 emitter với marker; chưa đối chiếu trực quan đầy đủ với fruit gốc.
- Magnet và Dragon (East) vẫn thiếu model. Empyrean đỏ bị từ chối vì file mang tên Empyrean thực tế có cùng model, mesh và texture Galaxy; chưa có mẫu đỏ riêng.
- Galaxy, Fiend/Yeti, Arcsteel và Starlight giữ nguồn hiện có; không thay bằng fruit khác. Các skin thiếu nguồn vẫn được ghi riêng trong [báo cáo](../data/revision34-check-2026-12-02.json).

Kiểm thử Client Play bao gồm tiêu thụ/rollback, chống thao tác trùng, ánh xạ skin, ngưỡng Mastery, Simulation, All Shop và Native Items. Tám kiểm thử Python builder đã qua. Model riêng, dữ liệu tài khoản và source probe không đi kèm bản phát hành.
