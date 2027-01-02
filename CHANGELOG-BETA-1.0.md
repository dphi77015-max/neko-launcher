# Neko Launcher — Beta 1.0

Bản beta đầu tiên sau khi gộp toàn bộ bản sửa. Gói cài đặt mới:
- `NekoLauncher-Beta-1.0.ipa` (AltStore / Sideloadly / TrollStore)
- `NekoLauncher-Beta-1.0.tipa` (TrollStore)

## Đã sửa

### 1. Lỗi nghiêm trọng
- **Đăng nhập Microsoft bị văng ở bước 5/5**: gán callback `whenItemSelected` cho danh sách tài khoản, lưu tài khoản vừa đăng nhập, tải lại danh sách, báo đổi hồ sơ. Thêm kiểm tra `nil` ở mọi chỗ gọi callback.
- **Đăng nhập Microsoft lỗi có thể văng**: chặn `errorData` nil, chặn `status` là chuỗi bị gọi như `NSError`, chặn phản hồi thiếu token/UUID, kiểm tra dữ liệu trước khi lưu Keychain.
- **Sửa phiên bản xóa mất Fabric/Forge**: không xóa thư mục phiên bản trước khi tải. Sao lưu thư mục cũ, chỉ xóa bản sao khi tải xong; tải lỗi thì khôi phục nguyên vẹn JSON của Fabric/Forge/Quilt/NeoForge.
- **Đọc JSON hỏng gây lỗi**: dùng `parseJSONFromFile` cho tài khoản, HUD, danh sách phiên bản, metadata mod, cấu hình Hiiro và bản ghi Safe Mode.

### 2. Giao diện
- **Home**: chia 2 cột khi màn nằm ngang, avatar nhỏ lại, nút CHƠI luôn hiện.
- **Safe area**: nội dung không bị các thanh che.
- **Mods**: ô tìm kiếm có nền, viền, chữ gợi ý rõ.
- **HUD Studio**: xếp lưới 2 cột, nhãn widget không chồng nhau, kéo thả không ra ngoài khung; bản lưu cũ tự sửa bố cục.
- **Edit profile**: bảng chọn phiên bản thấp lại, toàn app giao diện tối.
- **Microsoft**: màn tài khoản nền tối, có tiêu đề và nút đóng, hiện tiến trình và lỗi.
- **Versions**: bản đang dùng hiện "Đang dùng ✓" và khóa nút Dùng/Xóa.
- **Tên app**: đổi thành "Neko Launcher".
- **Tiếng Việt / tiếng Anh**: thêm 144 chuỗi; nhãn và nút chính tự dịch theo ngôn ngữ máy.
- **Vùng bấm**: nút và nút icon cao tối thiểu 44pt.

### 3. Cài Minecraft và mod (học theo Witch Launcher)
- **Cài phiên bản Minecraft đầy đủ**: lấy JSON phiên bản từ Mojang, lưu vào `versions/<id>/`, tải client jar, thư viện, natives, assets.
- **Loader**: lấy danh sách Fabric, Quilt, Forge, NeoForge.
- **Fabric / Quilt**: tải JSON profile loader, lưu vào `versions/<ten>/`, rồi cài phiên bản gốc Minecraft.
- **Forge / NeoForge**: mở trình cài Forge/NeoForge của launcher.
- **Mods**: chọn nguồn Modrinth hoặc CurseForge; nhập API key CurseForge của riêng bạn (lưu trên máy); tìm kiếm và cài mod.
- **Phụ thuộc**: tự cài mod phụ thuộc bắt buộc của Modrinth và CurseForge.
- **Phân trang**: nút "Load more" tải thêm kết quả.
- **Lọc phiên bản**: lọc All/Release/Snapshot/Beta/Alpha và tìm kiếm phiên bản.
- **HUD**: bỏ các bật/tắt tạo lợi thế PvP: Anti Bot, Fast Break, Auto Tool.

### 4. Dọn dẹp
- Xóa `Natives/build_dbg` và `Natives/build_ltw` khỏi git, thêm vào `.gitignore`.
- Đổi tên gói build thành `NekoLauncher-Beta-1.0`.
- Phiên bản app trong `Info.plist`: `1.0 Beta 1` (build `1.0.0`).

## Chưa có trong Beta 1.0
- Ely.by qua authlib-injector và lưu token trong Keychain.
- Áp dụng skin trong game.
- Mod HUD Fabric đọc `config/neko-hud.json`.
- Nối biến `HIIRO_*` vào renderer hoặc ẩn cài đặt đó.
- Cài modpack CurseForge (.zip) đầy đủ.

## Chưa kiểm tra trên máy
Các phần sau mới được kiểm tra bằng biên dịch:
- Đăng nhập Microsoft đến bước 5/5 và khi lỗi mạng.
- Sửa phiên bản Fabric/Forge và khôi phục khi tải lỗi.
- Tải và chạy một phiên bản Minecraft đầy đủ.
- Cài Fabric/Quilt/Forge/NeoForge.
- Tìm và cài mod từ CurseForge bằng API key, tự cài mod phụ thuộc.
- Giao diện xoay ngang và tiếng Việt.

## Cập nhật giao diện kiểu Zalith Launcher 2 và logo
- **Màu giao diện**: dùng bảng màu tối của Zalith Launcher 2 (nền nâu cam `#1C110E`, thẻ `#291D19`, nút chính cam `#C4502B`, chữ phụ `#DFC0B7`). Thẻ bo góc 24pt.
- **Logo app**: thay toàn bộ icon iOS (Light, Dark, Development, iPad, 120/152px) bằng logo mèo Neko pixel. Logo trong app cũng đổi màu theo bảng màu mới.
- **Renderer**: giữ đủ bộ renderer như Witch Launcher: Auto, GL4ES, ANGLE, MobileGlues, LTW, Zink (Vulkan), Vulkan. Không xóa renderer nào.

## Sửa lỗi văng ngay khi mở app
- **Nguyên nhân**: sau khi xóa Hiiro MC Render, file `MinevexHiiroUI.m` bị xóa theo. File này chứa phần code của hai màn `MinevexSettingsViewController` và `MinevexRendererViewController`. Hai lớp vẫn được khai báo và gọi ở chỗ khác nhưng không còn code. Khi mở app, iOS không tìm thấy hai lớp này nên văng ngay, trước cả khi màn hình chính hiện ra.
- **Đã sửa**: thêm `Natives/MinevexSettingsRenderer.m`, viết lại màn Renderer (chọn backend, độ phân giải, MobileGlues, Zink, đặt lại mặc định) và màn Settings (preflight, Safe Mode, renderer, Java/RAM, chẩn đoán). Bỏ màn hình chẩn đoán xanh, mở lại giao diện chính.
- **Chưa kiểm tra trên máy**: cần cài bản mới và mở app để xác nhận.
