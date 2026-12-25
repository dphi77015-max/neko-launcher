<div align="center">

<img src="assets/logo.png" alt="Logo Neko Launcher" width="120" />

# Neko Launcher

**Trình khởi chạy Minecraft: Java Edition cho iOS & iPadOS**

[![Nền tảng](https://img.shields.io/badge/N%E1%BB%81n%20t%E1%BA%A3ng-iOS%20%7C%20iPadOS-000000?style=flat-square&logo=apple&logoColor=white)](#)
[![Nền tảng gốc](https://img.shields.io/badge/N%E1%BB%81n%20g%E1%BB%91c-Amethyst--iOS--25-purple?style=flat-square)](#)
[![Trạng thái](https://img.shields.io/badge/Tr%E1%BA%A1ng%20th%C3%A1i-Beta%200.1-orange?style=flat-square)](#)
[![Giấy phép](https://img.shields.io/badge/Gi%E1%BA%A5y%20ph%C3%A9p-GPL--3.0-blue?style=flat-square)](LICENSE)

[![Discord](https://img.shields.io/badge/Discord-Tham%20gia%20Server-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/NtbvFpeJGy)
[![TikTok Chính](https://img.shields.io/badge/TikTok-@hiiromc-000000?style=for-the-badge&logo=tiktok&logoColor=white)](https://www.tiktok.com/@hiiromc)
[![TikTok Phụ](https://img.shields.io/badge/TikTok-@hiiro__mc13-000000?style=for-the-badge&logo=tiktok&logoColor=white)](https://www.tiktok.com/@hiiro_mc13)

*Bản phát triển độc lập dựa trên mã nguồn `Amethyst-iOS-25`, mang Minecraft: Java Edition lên iPhone và iPad với nhận diện Neko.*

[Tải xuống](#tải-xuống) • [Cài đặt](#cài-đặt) • [Bật JIT](#bật-jit) • [Build từ mã nguồn](#build-từ-mã-nguồn) • [Cộng đồng](#cộng-đồng)

</div>

---

> [!IMPORTANT]
> **Thông báo kho lưu trữ chính thức:** Đây là repository chính thức của **Neko Launcher** (`dphi77015-max/neko-launcher`). Cảnh giác với các bản fork không chính thức, reup hoặc trang gương — luôn kiểm tra chủ sở hữu và đường dẫn trước khi tải file `.ipa` hoặc `.tipa`.

---

## Tổng quan

**Neko Launcher** là trình khởi chạy độc lập dành cho **Minecraft: Java Edition** trên iOS và iPadOS, phát triển dựa trên nền tảng của Boardwalk, cộng đồng PojavLauncher, Amethyst-iOS và `Amethyst-iOS-25`.

Dự án ưu tiên sự gọn nhẹ, ổn định và dễ bảo trì, đồng thời tinh chỉnh thao tác chuột/bàn phím OTG, cấu hình Java Runtime và giao diện Neko.

> [!NOTE]
> **Beta 0.1** là bản thử nghiệm ban đầu. Ở giai đoạn này, Neko Launcher chưa khác biệt nhiều về cốt lõi so với các launcher cùng họ như Witch Launcher hay Amethyst, và độ tương thích thiết bị vẫn đang được kiểm chứng.

---

## Có gì mới trong Beta 0.1

### Cải tiến
- Giữ nguyên nhận diện thương hiệu và logo Neko.
- Cải thiện chuột OTG: ẩn con trỏ khi kéo và chỉ chuyển động chuột khi đã bắt con trỏ.
- Hạ ngưỡng thời gian nhấn tối thiểu xuống **1 ms**.

### Sửa lỗi
- Sửa lỗi lặp ký tự bàn phím.
- Tinh chỉnh xử lý sự kiện chuột và bàn phím.

### Build & Runtime
- Cập nhật quy trình đóng gói `.ipa`.
- Điều chỉnh cấu hình Java Runtime.
- Chuẩn hóa luồng build trên GitHub Actions.

---

## Tải xuống

### Bản Beta / Nightly (GitHub Actions)

> [!CAUTION]
> Bản Beta và Nightly chỉ phục vụ thử nghiệm, có thể văng app hoặc còn lỗi chưa hoàn thiện. **Không** tải `Source code (zip / tar.gz)` hay gói dự phòng Linux nếu bạn chỉ cần cài trên iOS/iPadOS.

1. Mở tab **Actions** của repository.
2. Chọn workflow **Build iOS beta IPA**.
3. Mở lần chạy thành công mới nhất (**Success**).
4. Cuộn xuống mục **Artifacts** và tải **`neko-launcher-beta-0.1`**.

---

## Cài đặt

> [!WARNING]
> Chỉ tải công cụ sideload và gói `.ipa` / `.tipa` từ nguồn chính thức hoặc đáng tin cậy. Người duy trì không chịu trách nhiệm cho sự cố thiết bị do bản build không rõ nguồn.

Các bản build từ GitHub Actions chưa được ký sẵn và cần sideload:

### TrollStore *(Khuyên dùng trên iOS tương thích)*
- Ký vĩnh viễn, tự có quyền JIT và giới hạn bộ nhớ rộng hơn.
- Tải gói `.tipa` (khi có) và chia sẻ trực tiếp sang **TrollStore**.

### AltStore / SideStore
- Cần gia hạn ký định kỳ và chứng chỉ dev có bật `com.apple.security.get-task-allow` (chứng chỉ phân phối thường không hỗ trợ JIT).
- Nhập file `.ipa` vào **AltStore**, **SideStore** hoặc **Feather** để cài.

---

## Bật JIT

Minecraft: Java Edition bắt buộc có **JIT (Just-In-Time compilation)** mới khởi chạy được:

- **TrollStore:** Tự bật JIT khi mở ứng dụng.
- **SideStore / AltStore:** Bật JIT từ app sideload hoặc qua **StikDebug** / **LocalDevVPN** (`CS_DEBUGGED`) trước khi vào game, và giữ tunnel/debugger hoạt động suốt lúc chơi.

---

## Build từ mã nguồn

### Yêu cầu
- macOS có Xcode & iOS SDK
- Java 8
- GNU Make (`gmake`)
- `wget` và `ldid`

### Lệnh build
Chạy tại thư mục gốc của repository:

```bash
gmake dsym package PLATFORM=2
