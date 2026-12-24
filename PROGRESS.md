# Tiến độ Neko Launcher iOS

## Khôi phục đường build trên nền Prisma

- Mốc xuất phát là `55b139cfa4f308c310a523af7f59e0b8d3fc26b4`, nhánh `neko-dev-20261223`. Đã đọc báo cáo audit và đối chiếu cách đóng gói trên `main`, Witch và Prisma.
- Hai tệp workflow có hậu tố `.txt` là cấu hình lưu lại. Workflow hoạt động chỉ build trên Actions, dùng gói full và lưu artifact theo run. Cổng kiểm IPA yêu cầu có cả Swift/JIT helper và bốn JRE.
- SHA-256 archive được pin theo metadata của release [Witch JDK-Java_iOS 20261108](https://github.com/Witch-Launcher/JDK-Java_iOS/releases/tag/jre-runtimes-20261108). Script kiểm SHA-256 trước khi bung, kiểm đường dẫn và kiến trúc, rồi ghi riêng hash archive và `libjvm.dylib`.
- Run macOS Intel cũ `51366610672` không có runner được gán và không có bước chạy. Run Ubuntu `51374955743` thuộc bản Amethyst thử nghiệm. Cần kết quả mới đúng commit Prisma để bàn giao.
- Đã kiểm bốn archive và JVM iPhoneOS arm64. Bản vá FFM Prisma từ chối JVM 21 và 25 của Witch vì khác binary đã pin. Workflow hiện giữ nguyên cổng này, nên chưa thể đóng gói từ bộ runtime đó.
- Còn xác minh runtime tương thích với các bản vá JVM của Prisma, renderer, chuột, bản dịch, signing và UI. Chưa xác minh trên iPhone 14 Pro.

## Kiểm tra tích hợp

- Cả bốn archive Witch có SHA-256 khớp metadata. Witch thay đổi `libjvm.dylib` của Java 21 và 25 nên cổng FFM từ chối chúng. Đối chiếu hai release Witch, JRE25 từ catsruledogs và CDN AngelAura. Hai JVM CDN khớp đúng hash Prisma đã pin từ commit nền. Các tệp thường cùng tên khác trong hai bản CDN và Witch tương ứng trùng byte. CI dùng phần còn lại từ archive Witch đã kiểm SHA-256 và chỉ lấy hai JVM từ CDN sau khi so với hash Prisma có sẵn.
- Java 17 Witch có SHA-256 của `libjvm.dylib` là `bf0f3fcdbf111e884add84d30695b55bd5aaeb431b2dd47afb690c6e3a860f40`. Giá trị này khác các profile Amethyst cũ. Chưa tìm được log của lần lỗi Java 17 ban đầu.
- Renderer dùng danh mục trong bundle để kiểm ID, đường dẫn, dung lượng và SHA-256. Cả ba ZIP đã qua kiểm CRC và checksum. Dịch tên/mô tả mới và thông báo quyền thêm ảnh.
- Trình nhập Java dùng staging riêng, chặn đường dẫn thoát thư mục và kiểm symlink, đọc metadata chịu lỗi, công bố sau khi giải nén. Chưa chạy UI import trên thiết bị.
- Đối chiếu HynisJE theo audit và Neko main. Áp dụng phần dọn callback nút chuột khi ngắt kết nối từ main, bổ sung dọn callback cuộn, sửa tên preference và đăng ký chuột đã kết nối. Chưa kiểm chuột OTG thực tế.
- Metadata chính thức Mojang yêu cầu Java 25 cho Minecraft 26.2. Fabric trả profile `fabric-loader-0.20.1-26.2` kế thừa `26.2` và dùng `KnotClient`. Đây là kiểm metadata, chưa chạy game.
- UI smoke đã đổi runner từ macOS 13 sang macOS 26. Nguồn launcher và submodule được đóng gói cùng artifact khi build thành công.

## Bảo vệ pairing và chuẩn bị PR

- Tệp pairing mới lưu trong Application Support. Dùng iOS Data Protection, quyền file 0600 và đánh dấu loại khỏi backup. Duy trì đọc tệp cũ trong Documents. Xuất theo yêu cầu qua bản sao tạm có dọn sau khi đóng bảng chia sẻ. Giao diện JIT đã cập nhật tiếng Việt.
- Giữ thông báo giấy phép JRE khi đóng gói và đưa LICENSE launcher vào bundle. Vẫn cần đối chiếu Corresponding Source của từng binary phân phối.
- GitHub báo `neko-dev-20261223` và `main` không chung lịch sử. Commit nối lịch sử chỉ dùng để mở PR review, giữ nguyên cây Prisma và không thay đổi ref `main`.
- Job thử Swift Ubuntu kiểm tra khả năng nạp thư viện chuẩn của target iOS 26. Run Linux slim trước đây chỉ xác minh launcher Amethyst không Swift, nên không dùng làm bản bàn giao.

## Trạng thái bàn giao

- PR nháp [#1](https://github.com/dphi77015-max/neko-launcher/pull/1) đã mở. Nhánh `main` vẫn ở `3f7b23c1`. Commit nối lịch sử `6b763288` có cây giống hệt cha Prisma.
- [Actions preflight](https://github.com/dphi77015-max/neko-launcher/actions/runs/51464675512/job/159038494260) đã xác minh bốn JRE, ba ZIP renderer, cú pháp các bản dịch và áp dụng bản vá FFM cho Java 21/25.
- [Thử Swift trên Ubuntu](https://github.com/dphi77015-max/neko-launcher/actions/runs/51465201690/job/159040284647) chạy Swift 6.4.3 và báo thiếu thư viện chuẩn cho target `arm64-apple-ios26.0`. Không tạo IPA trong job này.
- [Runner macOS Intel](https://github.com/dphi77015-max/neko-launcher/actions/runs/51465201690/job/159040284653) đã nhận job. Lượt đóng gói bị dừng khi phát hiện đường khởi chạy Prisma đang dùng mã vô hiệu hoá xác thực chữ ký thư viện iOS, trái điều kiện giữ kiểm tra bảo mật. Workflow nay kiểm điều kiện này trước khi cấp job đóng gói. Chưa có IPA, tIPA hoặc SHA-256 của artifact bàn giao.
- Kiểm cú pháp bản dịch chưa chứng minh Việt hoá toàn bộ. So khớp bảng Anh/Vi cho thấy 3.302 giá trị có dấu cách còn giống hệt tiếng Anh, gồm cả chuỗi trung tính như tên tính năng. Chưa chạy UI smoke, chuột OTG, trình kết xuất, JIT tự động hoặc Minecraft trên iPhone thật. Luồng chia sẻ log hiện có vẫn cần rà soát riêng về dữ liệu và điểm nhận.

## Kiểm lại gói Linux trên Actions

- [Run 51479456057](https://github.com/dphi77015-max/neko-launcher/actions/runs/51479456057) hoàn thành cả hai job trên Ubuntu. Gói IPA và tIPA từ run Linux cũ `51374955743` vượt kiểm ZIP CRC, Info.plist và executable arm64. Kiểm trực tiếp bundle xác nhận cả hai thiếu JRE 8/17/21/25, Swift PrismaJITHelper và libPrismaJITCoordinator. IPA slim có 35.398.966 byte, SHA-256 `e1f37dba6efa06e8d74ca38a154889303493af20f3b003b9b25ed08fee7cec3e`.
- Nhánh Prisma qua kiểm độc lập cú pháp bản dịch, ba ZIP renderer, nguồn và SHA-256 của bốn JRE. Chạy lại bản vá FFM lần hai giữ nguyên byte JVM 21 và 25. Đây là test gói Linux đã có và dependency Prisma, chưa chạy UI hoặc game trên iOS và không tạo IPA mới.

## Đóng gói theo cơ chế ký iOS

- Bỏ hai đường thay đổi xác thực thư viện và việc sửa platform/chữ ký Mach-O lúc nạp. Renderer, JVM và mod đi qua `dlopen` của iOS. Renderer có thể dùng đường dự phòng sẵn có khi loader từ chối plugin.
- Bản IPA thử nghiệm dùng chữ ký ad hoc. Cấu hình sideload giữ quyền debug phát triển và bỏ entitlement riêng của hệ thống/TrollStore. Để cài trên iPhone thường, cần ký lại toàn bộ executable và thư viện với provisioning profile hợp lệ.
- Chuyển job build và UI sang macOS Intel, loại runner đã nhận job trước đó.
- Bổ sung build native JNA 5.13.0 cho iPhoneOS arm64 từ commit đã pin của dự án JNA, theo công thức trong [Amethyst-iOS-MyRemastered PR #178](https://github.com/herbrine8403/Amethyst-iOS-MyRemastered/pull/178). Đưa mã nguồn JNA/libffi theo artifact và cấu hình JVM nạp thư viện từ bundle.
- Đóng gói Zink Mesa 26 từ ZIP đã pin SHA-256, kiểm manifest, thành viên ZIP và CRC. Dùng cơ chế đăng ký renderer có sẵn của Prisma và ưu tiên thư viện trong bundle cho đúng phiên bản Zink tích hợp.
- Kiểm header Mach-O của các framework/dylib có sẵn. Tìm thấy SPNG được biên dịch cho macOS, thêm bước build lại JNI LWJGL SPNG cho iPhoneOS từ commit LWJGL 3.4.1, kèm mã nguồn.
- Bỏ chức năng gửi log và metadata sang logshare.cn/mclo.gs. Vẫn xem log trong app và xuất file bằng bảng chia sẻ của iOS.
- Dịch thêm nhãn và mô tả trong cài đặt đồ họa, Java, điều khiển, JIT và giới thiệu. Kiểm cú pháp tệp .strings và đối chiếu placeholder của các mục đã sửa.
- Thêm cách chọn Xcode 26.x trên runner macOS có Xcode 16 mặc định để có thể thử cả macOS 15 khi hàng đợi macOS 26 bị nghẽn.
- Runner macOS Intel đã nhận các job Neko và UI. Tách `ldid` khỏi bước Homebrew bằng binary chính thức của Procursus, pin SHA-256 theo metadata release cho từng kiến trúc và thêm giới hạn thời gian cài toolchain.
- [UI smoke 51482978034](https://github.com/dphi77015-max/neko-launcher/actions/runs/51482978034) chạy trên Xcode 26.6, SDK mô phỏng 26.5. Lỗi biên dịch là phần thẻ QQ cũ tham chiếu `ame217_qqGroup` đã bị xóa. Đã bỏ phương thức không còn được gọi, đổi liên kết Giới thiệu về repo Neko và bổ sung trigger kiểm lại màn hình này.
- Cổng kiểm IPA xác thực symlink trước khi giải nén, kiểm thư viện lõi của từng Java, xác nhận Mach-O có chữ ký và so entitlement ad hoc với cấu hình đã định.
- Kiểm đúng diff chuột của HynisJE: `b10e2ee92e57468b97f48e8a344da0d379a1ed6a` thêm UIPointerInteraction, `e4a8110ebb9d6017f101a75322aa61491e132818` dùng đúng API ẩn con trỏ. Áp dụng phần cập nhật hình con trỏ vào vùng điều khiển của Prisma, giữ đường delta của chuột cho cả menu trong game. Chưa kiểm trên iPhone với chuột thật.
- Log từ build `51481165973` xác nhận Homebrew đang biên dịch chuỗi phụ thuộc của wget trên Intel (pkgconf, libunistring, OpenSSL), trước khi tới mã launcher. Dùng curl có sẵn và cài Meson/Ninja qua môi trường Python để tránh vòng nâng cấp này. Đã hủy các lượt cũ kẹt ở khâu cài công cụ để nhường runner cho nhánh mới.
- [Build 51485910144](https://github.com/dphi77015-max/neko-launcher/actions/runs/51485910144) đã qua khâu cài công cụ, đóng gói mã nguồn và biên dịch JNA native. `vtool` xác nhận platform iPhoneOS. Bước tiếp theo phát hiện thiếu cấu hình nền tảng trong header LWJGL SPNG. Đã bổ sung cờ và đường dẫn header Darwin arm64 từ LWJGL 3.4.1; lấy trực tiếp nguồn libffi arm64 cho JNA để bỏ lỗi phụ từ bộ sinh dành cho nhiều kiến trúc cũ.
- Lượt build kế tiếp đã qua JNA và SPNG native. Rà soát Makefile trong lúc chờ thấy bản chuyển wget sang curl đặt sai dấu phân cách ở hai recipe Mesa và nhánh tải JRE cũ. Đã kiểm cú pháp shell các recipe sau khi sửa. Build dùng JRE đã staging từ script kiểm SHA-256; Makefile báo thiếu runtime nếu bước staging chưa chạy.
- [Build 51487898033](https://github.com/dphi77015-max/neko-launcher/actions/runs/51487898033) biên dịch thành công SPNG, MobileGlues và ba binary Swift JIT. CMake dừng vì còn tham chiếu đến `AmeTelemetry.m` đã bị xóa khỏi cây Prisma. Đã bỏ tham chiếu. VirGL cũng báo lỗi cú pháp ở recipe cũ trước bước tải Mesa, đã sửa ở commit trước. Bổ sung SHA-256 theo ghi chú phát hành chính thức của [Mesa 25.0.7](https://docs.mesa3d.org/relnotes/25.0.7.html#sha-checksums) và [Mesa 26.3.1](https://docs.mesa3d.org/relnotes/26.3.1.html#sha-checksums) cho hai recipe giải nén.
- [UI smoke 51485210377](https://github.com/dphi77015-max/neko-launcher/actions/runs/51485210377) qua kiểm cú pháp, 16 ảnh giao diện iPhone sáng/tối và 7 bước shell. [Artifact UI](https://github.com/dphi77015-max/neko-launcher/actions/runs/51485210377/artifacts/17729156514) đã tải và đối chiếu đủ 16 ảnh. Job cũ bỏ qua iPad vì ép dùng iOS 18.6 trên runner chỉ có iOS 26.x. Script nay chọn iPad với runtime có sẵn, xác nhận lệnh mở từng màn hình và tính thiếu ảnh iPad là lỗi. Preview nay dùng bảng tiếng Việt của launcher.
- [Build 51490403419](https://github.com/dphi77015-max/neko-launcher/actions/runs/51490403419) qua CMake generate và đi vào biên dịch app. Clang báo biến cục bộ `fm` ở bước nạp renderer trùng macro có sẵn trong JavaLauncher.m. Bỏ khai báo cục bộ để dùng macro của tệp.
- [UI smoke 51490762583](https://github.com/dphi77015-max/neko-launcher/actions/runs/51490762583) hết thời gian nhưng xuất được hai ảnh iPad. Ảnh xác nhận có tải bảng tiếng Việt và vẫn còn nhãn tiếng Anh ở trang chủ. Đã dịch các nhãn trang chủ, phiên bản, tra cứu mod và tài khoản, kiểm cú pháp cùng placeholder. Đã tách lượt chạy preview khỏi shell để dành thời gian riêng cho iPad.
- [Build 51508677485](https://github.com/dphi77015-max/neko-launcher/actions/runs/51508677485) tạo được IPA. Cổng xác minh đã bung được ZIP rồi dừng vì Xcode `lipo` đọc đường dẫn executable như tên kiến trúc khi đường dẫn đứng sau `-verify_arch`. Đã sửa thứ tự tham số. Workflow chỉ công bố tên artifact bàn giao khi qua xác minh. Nếu riêng cổng xác minh lỗi, giữ đầu vào chẩn đoán một ngày để xem lại.

## Artifact Prisma đầy đủ từ GitHub Actions

- [Build 51511995177](https://github.com/dphi77015-max/neko-launcher/actions/runs/51511995177) thành công trên macOS Intel cho commit `83063fc215f4b9079bf01bf0c7d4d6e7bc17ce69`. [Artifact NekoLauncher-Full](https://github.com/dphi77015-max/neko-launcher/actions/runs/51511995177/artifacts/17739099581) chứa IPA, mã nguồn launcher kèm submodule, mã nguồn JNA/LWJGL, COMMIT và SHA256SUMS.
- `NekoLauncher-Full.ipa` có 240.703.700 byte. Actions ghi SHA-256 `4241fb047679216b5943ed7af40fc929a377d7b6876c7e8e1e63745277bcf919`. Đã mở lại gói tải về và kiểm Info.plist, executable arm64, bốn JVM, renderer, Swift JIT và tài nguyên tiếng Việt. Bỏ tính lại SHA-256 trên máy Android theo yêu cầu. Các bước kiểm SHA-256 khi tải dependency vẫn chạy trong CI.
- iPhone mô phỏng đã qua 7 bước smoke và xuất 16 ảnh. Hai ảnh iPad xác nhận preview khởi chạy, nhưng các lượt mới hết thời gian trước khi toàn bài hoàn thành. Chưa xác nhận cài đặt, JIT/pairing, chuột OTG, renderer hoặc Minecraft 26.2 Fabric 0.20.1 trên iPhone 14 Pro iOS 27.2.1.
- IPA ký ad hoc cho thử nghiệm. Máy đích cần ký lại với provisioning hợp lệ. Không bàn giao tIPA cho máy đích. PR tiếp tục ở trạng thái nháp trong khi còn kiểm thử thiết bị, Việt hoá và đối chiếu Corresponding Source của một số binary upstream.
