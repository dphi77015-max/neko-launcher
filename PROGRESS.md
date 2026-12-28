# Neko Launcher trên nền Amethyst

- Tách nhánh `neko-amethyst-20261224` từ main Amethyst `3f7b23c1`. Bản Prisma cùng công việc dịch được lưu riêng trong stash cục bộ của worktree cũ.
- Port cách ẩn con trỏ khi gameplay grab từ HynisJE `b10e2ee9` và `e4a8110e`. Xóa callback cuộn khi mất kết nối, sửa khóa tùy chọn và đăng ký chuột đã kết nối. Chưa kiểm chuột OTG trên iPhone.
- Áp dụng nguyên tắc đóng gói từ HynisJE `be499673`: chỉ một bản LWJGL, nằm ngoài wildcard classpath và được JVM chỉ định rõ. Vẫn dùng jar được build cùng lõi Amethyst.
- Đổi URL scheme app sang `neko-launcher`, giữ Bundle ID Neko hiện có và gỡ hai bảng locale zh của launcher. Giữ LICENSE.
- Bước launch kiểm renderer được đăng ký và có file trong bundle. Cấu hình GL4ES hay ANGLE trên phiên bản yêu cầu Java 25 được chuyển sang Auto theo giới hạn đường khởi chạy hiện có.

- Cập nhật màu nhấn cho giao diện sáng/tối, đồng bộ thanh điều hướng và giới hạn độ rộng sidebar trên iPad. Đặt tiêu đề sidebar thành Neko Launcher. Giữ giấy phép trong app cũng như thông báo pháp lý đi kèm các JRE.
- Nếu nạp renderer hoặc khởi tạo bridge thất bại, luồng tạo context trả lỗi thay vì gọi callback khi chưa khởi tạo. Đây là bảo vệ cho lỗi khởi tạo, chưa có xác nhận chuyển đổi renderer trên thiết bị.
- [Build Amethyst đầu tiên](https://github.com/dphi77015-max/neko-launcher/actions/runs/51538080810) đã nhận runner macOS. Các bản build của nhánh Prisma không đại diện cho nhánh này.

- Đã thêm ba đường renderer vào cùng danh mục: Zink Mesa 26 từ Prisma, GL4Metal từ HynisJE và MobileGL Direct Vulkan từ Witch pre-release. MobileGL dùng tên dylib MoltenVK riêng. Giữ nguyên TinyGL4ANGLE và các đường Amethyst.
- Thêm workflow simulator cho menu dùng cùng danh mục với launcher. Bài kiểm chọn Zink 26 và xuất ảnh iPhone/iPad. Preview này không nạp JVM hoặc dylib iPhoneOS.
- Nguồn, commit và phần còn cần đối chiếu ghi tại `renderer-sources/README.md`. TGLES/TGLMT, các biến thể ANGLE của Witch và các biến thể khác chưa được xác nhận tương thích hoặc đủ nguồn.

- Đổi tên executable và app bundle thành `NekoLauncher`, giữ vùng dữ liệu cũ để launcher đọc được profile. Gói đầy đủ mang tên `NekoLauncher-Full.ipa` và `NekoLauncher-Full.tipa`. Workflow ghi commit và SHA-256 của mỗi gói, xuất gói mã nguồn theo đúng commit.
- Kiểm tra trực tiếp metadata Mach-O của Vulkan loader, yêu cầu iOS 26.2. Zink kiểm phiên bản này trước khi nạp. Không ghi đè deployment target trên dylib đã được đánh dấu iPhoneOS.
- Workflow kiểm cả hai gói, xác nhận bốn `libjvm.dylib`, kiến trúc native và đường dẫn liên kết MoltenVK riêng của Witch. Chưa có kết quả của bản build hoặc simulator cho commit tích hợp mới nhất.

- Trang News hiện là màn hình Neko dùng màu hệ thống, Dynamic Type và safe area. Loại bỏ trang tin upstream tự tải và yêu cầu ảnh đại diện tới mc-heads.net, kể cả URL lưu từ bản trước.
- Hai màn hình chọn renderer ghi rõ tùy chọn không khả dụng trên bản cài hiện tại. Launch vẫn đánh giá yêu cầu Java của phiên bản Minecraft đã chọn. Smoke test tìm hàng Zink qua ID thay vì chỉ số cố định.

- Thêm lượt cross-build trên Ubuntu Actions dựa trên LLVM 20 và cây SDK Theos 16.5 khớp commit của lượt diagnostic trước. Lượt này yêu cầu đủ bốn JRE và toàn bộ renderer đã tích hợp, chạy cùng trình xác minh IPA. Bộ simulator vẫn cần macOS.

- CDN Java 8/17/21 của upstream trả HTTP 404. Nguồn mới là các runtime trong IPA Amethyst 2.1.3, được kiểm toàn bộ SHA-256 do GitHub Releases công bố. Chỉ trích ba cây runtime cần thiết, từ chối đường dẫn trùng, thoát thư mục hoặc symlink. Kiểm lại JVM arm64 và bản vá mirror mapping có sẵn trên 17/21. Java 25 vẫn dùng archive upstream đã pin. Kiểm trích xuất thành công cả ba runtime trên môi trường kiểm tra.
- Linux Actions đã qua checkout sau khi sửa tên cờ sparse checkout. Thay gói Perl không có trên Ubuntu 26.04 bằng `perl` và kiểm thử lại.
- Lượt Linux 51545049564 đã đến bước biên dịch native. Log xác định JavaLauncher thiếu `sys/mman.h` khi dùng SDK 16.5. Thêm header trực tiếp và bỏ sửa nguồn tạm từ workflow macOS.
- Lượt Linux 51545643668 đã qua lỗi header. Clang 20 báo không hạ được intrinsic PAC của fishhook. Khôi phục cấu hình LLVM theo từng file từ nhánh diagnostic thành công để biên dịch đúng chỉ thị PAC.
- Lượt Linux 51546346859 đã biên dịch qua fishhook. Xóa tham chiếu cũ tới view tiêu đề trong nút chia sẻ log và dùng view sidebar để neo popover trên iPad.
- Lượt Linux 51547019502 đến 95% target native. Bổ sung header Mach và mmap còn thiếu trong input bridge và utils để SDK cũ không phụ thuộc header kéo theo.
- Lượt Ubuntu 51547695164 đã link executable NekoLauncher và LTW. Bước make package bị chặn bởi kiểm tra gọi `lld` chung không có tham số. Chuyển sang kiểm đúng `ld64.lld --version`. Dùng cấu hình CMake Darwin của upstream GL4Metal cho cross-build.
- Lượt Ubuntu 51548175431 đã qua link và kiểm linker. Log job xác định JDK Linux thiếu lớp `com.apple.eawt.Application` của Apple ở thời điểm biên dịch. Khôi phục lời gọi phản chiếu đã dùng trong lượt diagnostic, giữ hành vi khi lớp có mặt trên runtime.
- Lượt Linux 51562256944 đã qua biên dịch Java và cài bốn runtime. SDK 16.5 thiếu các type Metal 4 mà GL4Metal dùng. Lượt Ubuntu tiếp theo dùng đúng dylib arm64 đã nằm trong commit HynisJE `be499673` với SHA-256 cố định. Workflow macOS vẫn build từ source.
- Bỏ Java agent Cosmetica và đổi DNS mặc định của launcher upstream. Giữ các đường tải dữ liệu và đăng nhập cần thiết.
- Ubuntu Actions [51563600993](https://github.com/dphi77015-max/neko-launcher/actions/runs/51563600993) đã build và kiểm cấu trúc IPA tại `2f4b8ff9`. Bổ sung bản `.tipa` theo cấu hình TrollStore sẵn có và gói mã nguồn ở đúng commit cho workflow Ubuntu. Mở rộng trình kiểm tra với tài nguyên giao diện, JIT, entitlements theo loại gói và CRC toàn bộ ZIP.
- Ubuntu Actions [51565162202](https://github.com/dphi77015-max/neko-launcher/actions/runs/51565162202) đã xuất IPA, tIPA và hai gói mã nguồn ở `2af0ad44`. Cả hai gói cài đặt qua kiểm bundle, JIT/UI, entitlements và CRC. Kiểm tra độc lập executable tải từ lượt trước phát hiện Mach-O đặt iOS 16.0 trong khi plist ghi 14.0. Đồng bộ plist với deployment target CMake và bắt buộc hai giá trị khớp trong lượt verify tiếp theo.
- Lượt Ubuntu [51566364715](https://github.com/dphi77015-max/neko-launcher/actions/runs/51566364715) build và kiểm đạt cả IPA và tIPA tại `91651cf405eb24c1d83effc0d1ba6ea144708b03`. Hai gói thống nhất deployment target iOS 16.0. [Artifact IPA/tIPA](https://github.com/dphi77015-max/neko-launcher/actions/runs/51566364715/artifacts/17760286227) và [artifact mã nguồn](https://github.com/dphi77015-max/neko-launcher/actions/runs/51566364715/artifacts/17758809246) có COMMIT và SHA256SUMS. Simulator ARM và Intel vẫn chờ runner. PR giữ nháp vì còn thiếu renderer, còn nguồn phụ thuộc cần đối chiếu và chưa thử OTG/JIT/gameplay trên iPhone.

## Checklist trước khi đóng gói lại

- [ ] Đối chiếu danh mục renderer của bốn nguồn với luồng cài đặt, profile và khởi chạy. Kiểm các biến thể ANGLE, TGLES/TGLMT, VirGL, NG-GL4ES, GL4ES ZL2 và những mục khác có trong mã nguồn upstream. Kiểm Mach-O, install name, thư viện phụ thuộc, khả năng tương thích Minecraft/iOS và giấy phép từng thư viện.
- [ ] Hoàn thiện JIT nội bộ. Nhập và lưu pairing file chỉ trên iPhone, kiểm signer/extension, tự bật khi launch, xác minh JIT thật, giữ luồng bật tay. Xác nhận helper nằm trong cả gói IPA và tIPA.
- [ ] Đối chiếu Java 8/17/21/25, lựa chọn runtime của Minecraft 26.2 / Fabric 0.20.1, nguồn và SHA-256 của runtime, giải nén an toàn, giấy phép và mã nguồn tương ứng.
- [ ] Rà lại phép chuyển focus/capture, cuộn, nút và bàn phím từ patch HynisJE đã tích hợp. Kiểm OTG thực tế khi có iPhone.
- [ ] Rà giao diện iPhone/iPad, chế độ sáng/tối, thương hiệu, locale Trung, đường dẫn network và attribution. Phần dịch song ngữ tiếp tục để riêng theo yêu cầu.
- [ ] Kiểm code, dependency và chạy các bài kiểm riêng của renderer/JIT trước khi đóng gói. Chạy smoke test menu trên iOS Simulator và ghi rõ phần cần iPhone thật.
- [ ] Khi các hạng mục triển khai đã đủ, chạy thử build miễn phí trên Actions, kiểm IPA/tIPA và mã nguồn ở đúng commit. Ghi SHA-256, dung lượng, log kiểm thử và kết quả trong PR. Giữ nguyên main.

Đang làm: TinyGL4ANGLE Metal lấy từ Witch pre-release, tách cặp EGL/GLES và ghép vào menu/khởi chạy. Kiểm tra nguồn và các dependency riêng trước khi chạy lại đóng gói.

- Đã nối TinyGL4ANGLE Metal, cặp EGL/GLES riêng và kiểm install name từ Witch pre-release. Đã viết luồng JIT trên Amethyst dùng extension Swift của Witch, StikJIT 2.0.1 build từ mã nguồn, nhập tệp trong Cài đặt, lưu riêng có bảo vệ và chạy khi Play nếu đủ điều kiện. Đã thêm kiểm tra CS_DEBUGGED và tình trạng debugger cho đường mirror mapping, timeout, hủy và nút bật thủ công.
- Workflow đóng gói yêu cầu helper Swift là artifact cùng commit. Lượt Ubuntu có thể dùng helper đã biên dịch từ job macOS và vẫn thực hiện cross-build phần launcher. Trình verify kiểm app extension, framework, bundle ID, version, arm64 và chữ ký. Chỉ thử riêng helper trước, chưa chạy đóng gói cuối.
- Đã thêm TGLMT từ mã nguồn ghim commit, với patch present RGBA → BGRA cho CAMetalLayer. Đường chọn renderer kiểm GPU Apple family 4, loại game Java 8, kiểm dependency và shader compiler đi kèm. Đã kiểm patch áp được trên đúng file upstream.
- GitHub trả HTTP 404 khi dispatch tên workflow helper mới từ nhánh chưa merge. Thêm thao tác kiểm riêng helper dưới workflow development đã được đăng ký và thao tác compile riêng TGLMT dưới workflow Ubuntu. Hai thao tác này không đóng gói IPA.
- Lượt TGLMT [51577204579](https://github.com/dphi77015-max/neko-launcher/actions/runs/51577204579) biên dịch đến `AppleMetalBridge.mm` và dòng gọi `MTLCopyAllDevices` bị SDK iOS từ chối. Thêm điều kiện chỉ biên dịch nhánh liệt kê GPU trên macOS. iOS tiếp tục dùng `MTLCreateSystemDefaultDevice`.
- Thêm GL4ES cổ điển ZL2 từ cây nguồn đã ghim trong nhánh Prisma. Launcher dùng EGL/GLES của ANGLE và khởi tạo GL4ES khi có EGL context hiện hành. Chặn các bản phát hành Minecraft sau 1.21.4 khi xác định được version ID và dùng Auto nếu không tương thích. Có build kiểm riêng và đưa nguồn kèm artifact.

## 2026-12-25

- Lượt Ubuntu [51719069574](https://github.com/dphi77015-max/neko-launcher/actions/runs/51719069574) build đạt IPA và tIPA tại `ba54c1ea`, gồm TinyGL4ANGLE Metal, TGLMT, GL4ES ZL2 và helper JIT. Helper JIT được cross-build trên Ubuntu (`scripts/build-neko-jit-helper-linux.sh`) vì GitHub không cấp runner macOS; hai symbol Swift runtime được resolve lúc chạy, cần kiểm trên iPhone thật.
- Chưa tích hợp từ Prisma: VGPU, VirGL, Metallum, NG-GL4ES, Mithril, MobileGL-gles. Chưa tích hợp TGLES và các biến thể ANGLE khác của Witch.
- Chưa chạy Simulator. Chưa thử renderer, OTG, JIT hay gameplay trên thiết bị.
