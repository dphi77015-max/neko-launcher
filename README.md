Neko Launcher

<div align="center">

A Minecraft: Java Edition Launcher for iOS & iPadOS

Được phát triển từ mã nguồn Amethyst-iOS-25, mang đến trải nghiệm Minecraft Java quen thuộc trên iOS với nhận diện thương hiệu Neko.

</div>

⸻

Giới thiệu | Introduction

Neko Launcher là một trình khởi chạy độc lập dành cho Minecraft: Java Edition trên các thiết bị iOS / iPadOS.

Dự án được phát triển dựa trên mã nguồn Amethyst-iOS-25, hướng đến việc xây dựng một launcher gọn nhẹ, ổn định, dễ bảo trì và có khả năng mở rộng trong tương lai.

Neko Launcher kế thừa nền tảng của Amethyst và PojavLauncher, đồng thời phát triển những cải tiến riêng về giao diện, khả năng điều khiển và môi trường chạy Java.

Lưu ý: Beta 0.1 là phiên bản thử nghiệm ban đầu. Hiện tại, Neko Launcher chưa có quá nhiều khác biệt về tính năng so với những launcher cùng nền tảng như Witch Launcher hoặc Amethyst.

Tính năng | Features

* Hỗ trợ khởi chạy Minecraft: Java Edition trên iOS / iPadOS.
* Hỗ trợ Java Runtime, bao gồm Java 25.
* Nhiều tùy chọn renderer.
* Giao diện tiếng Việt.
* Hỗ trợ điều khiển chuột và bàn phím.
* Hỗ trợ chuột, bàn phím thông qua OTG.
* Hỗ trợ điều khiển cảm ứng.
* Hỗ trợ tùy chỉnh môi trường chạy và cấu hình game.
* Hỗ trợ đóng gói IPA và tIPA phục vụ cài đặt ngoài App Store.

Thay đổi trong Beta 0.1 | What’s New

Cải tiến

* Giữ nguyên nhận diện thương hiệu và logo Neko.
* Cải thiện thao tác chuột OTG.
* Ẩn con trỏ khi đang kéo.
* Chỉ gửi chuyển động chuột khi đã bắt chuột.
* Cho phép đặt thời lượng nhấn tối thiểu xuống 1 ms.

Sửa lỗi

* Sửa lỗi gửi ký tự bàn phím lặp.
* Cải thiện xử lý sự kiện chuột và bàn phím.

Hệ thống

* Cập nhật quy trình đóng gói ứng dụng .ipa.
* Điều chỉnh cấu hình Java Runtime.
* Chuẩn hóa quy trình build trên GitHub Actions.

Tải xuống | Download

Bạn có thể tải phiên bản thử nghiệm mới nhất thông qua GitHub Actions:

Download Neko Launcher Beta

Hướng dẫn tải

1. Truy cập trang GitHub Actions của dự án.
2. Chọn workflow Build iOS beta IPA.
3. Mở lần chạy build mới nhất có trạng thái thành công.
4. Cuộn xuống phần Artifacts.
5. Tải artifact neko-launcher-beta-0.1.

Cài đặt | Installation

Các tệp IPA được tạo từ GitHub Actions là những bản build chưa được ký bằng chứng chỉ App Store.

Bạn cần sử dụng một trong những công cụ sau để ký và cài đặt:

* AltStore
* SideStore
* Feather
* TrollStore (đối với thiết bị và phiên bản iOS tương thích).

Lưu ý: Việc cài đặt phụ thuộc vào phương thức ký ứng dụng, chứng chỉ và khả năng tương thích của thiết bị.

Build từ mã nguồn | Building from Source

Yêu cầu môi trường

Quá trình build yêu cầu:

* macOS
* Xcode
* iOS SDK
* Java 8
* GNU Make
* wget
* ldid

Thực hiện build

Tại thư mục gốc của repository, chạy:

gmake dsym package PLATFORM=2

Thông tin build

Thành phần	Thông tin
Project	Neko Launcher
Platform	iOS / iPadOS
Bundle Identifier	io.github.dphi77015max.neko
Base project	Amethyst-iOS-25
Build system	GitHub Actions
Distribution	IPA / tIPA
Signing	Unsigned sideload builds
License	GPL-3.0

LWJGL Compatibility

Dự án sử dụng tệp lwjgl.jar tùy chỉnh được đặt tại thư mục gốc.

Đây là bản LWJGL 3.3.3 đã được điều chỉnh nhằm cung cấp khả năng tương thích với các lời gọi API LWJGL 3.4.1.

Không nên tự ý thay thế tệp này bằng một bản LWJGL thông thường nếu chưa kiểm tra khả năng tương thích.

Lộ trình phát triển | Roadmap

Neko Launcher được định hướng phát triển theo từng giai đoạn nhằm ưu tiên sự ổn định trước khi bổ sung những tính năng mới.

Giai đoạn 1 — Stability

* Đồng bộ các bản vá ổn định.
* Tối ưu điều khiển OTG.
* Cải thiện tương thích bàn phím và chuột.
* Chuẩn hóa quy trình build và release.
* Khắc phục những lỗi phát sinh từ Beta.

Giai đoạn 2 — Improvements

* Cải thiện quản lý Java Runtime.
* Nâng cấp hệ thống Profile.
* Phát triển giao diện tùy chỉnh riêng của Neko.
* Hoàn thiện trải nghiệm người dùng.
* Bổ sung tài liệu hướng dẫn.

Giai đoạn 3 — Expansion

* Tiếp tục cập nhật nền tảng từ upstream khi phù hợp.
* Tách biệt các module đặc thù của Neko.
* Tối ưu hiệu suất và khả năng tương thích.
* Phát triển những tính năng độc lập cho hệ sinh thái Neko.

Báo lỗi & Đóng góp | Issues & Contributions

Neko Launcher là dự án cộng đồng độc lập. Mọi báo cáo lỗi và đóng góp nên được gửi trực tiếp tại repository này.

Khi báo lỗi, vui lòng cung cấp:

* Dòng máy đang sử dụng.
* Phiên bản iOS / iPadOS.
* Phương thức ký và cài đặt ứng dụng.
* Phiên bản Minecraft.
* Java Runtime đang sử dụng.
* Log hoặc hình ảnh lỗi nếu có.

Đối với Pull Request, vui lòng mô tả rõ thay đổi, phạm vi chỉnh sửa và kết quả kiểm tra thực tế.

GitHub Issues

Cộng đồng | Community

Tham gia cộng đồng để theo dõi thông báo, cập nhật phiên bản và trao đổi về Neko Launcher.

* Bio: https://beacons.ai/hiiro_mc
* Discord: https://discord.gg/Jw7wCfHMyM
* GitHub: https://github.com/hiiromc/Neko-Launcher-iOS

Credits & Acknowledgements

Neko Launcher được xây dựng dựa trên nhiều dự án mã nguồn mở và các thành phần của cộng đồng Minecraft.

Xin gửi lời cảm ơn đến những cá nhân và nhóm phát triển đã đóng góp cho nền tảng này.

Source Projects

* Amethyst-iOS-25 — Mã nguồn nền tảng ban đầu.
* PojavLauncher — Nền tảng chạy Minecraft Java.
* vibecodest — Cảm ơn vì những đóng góp mã nguồn.
* MCHeads — Cung cấp Minecraft avatars.

Third-party Components & Licenses

Component	License
Caciocavallo	GNU GPLv2
jsr305	BSD 3-Clause
Boardwalk	Apache 2.0
GL4ES	MIT
Mesa 3D	MIT
MetalANGLE	BSD 2.0
MoltenVK	Apache 2.0
OpenAL Soft	LGPLv2
Azul Zulu JDK	GPLv2 + Classpath Exception
LWJGL3	BSD 3-Clause
LWJGLX	See upstream
DBNumberedSlider	Apache 2.0
fishhook	BSD 3-Clause
shaderc	Apache 2.0
NRFileManager	MPL-2.0
AltKit	See upstream
UnzipKit	BSD 2-Clause
DyldDeNeuralyzer	See upstream
LTW Render	LGPL-3.0

Vui lòng tham khảo giấy phép gốc của từng thành phần để biết đầy đủ điều khoản sử dụng và phân phối.

License & Disclaimer

Neko Launcher là một dự án cộng đồng độc lập, được phân phối theo giấy phép GNU General Public License v3.0 (GPL-3.0), tuân thủ các điều khoản áp dụng từ mã nguồn nền tảng.

Một số thành phần bên thứ ba có giấy phép riêng. Vui lòng tham khảo tệp LICENSE và thông tin giấy phép tương ứng.

Neko Launcher không được phát triển, tài trợ hoặc chứng thực bởi Mojang Studios hay Microsoft.

Minecraft là thương hiệu thuộc quyền sở hữu của Mojang Studios và Microsoft.

⸻

<div align="center">

NEKO LAUNCHER

Made for Minecraft. Built for iOS.

Thank you for supporting Neko Launcher!

</div>
