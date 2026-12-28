# Nguồn của trình hỗ trợ JIT

- Phần giao tiếp giữa launcher và app extension được chuyển từ Witch Launcher tại commit `c5ffaaf0e06649709b010529b9c45100e0b95d80`. Giấy phép của mã Witch ở `renderer-sources/LICENSE-Witch`.
- Framework StikJIT dùng phiên bản 2.0.1 tại commit `b3e01a30ded4cd0b27cf1b6bd42f123bbdf49c3a`. Workflow build framework từ mã nguồn và xuất archive đúng commit. Giấy phép MPL-2.0 đi cùng framework. Nguồn tại https://github.com/StikDebug/StikJIT/tree/b3e01a30ded4cd0b27cf1b6bd42f123bbdf49c3a.
- iPhone/iPad dùng chức năng gỡ lỗi trên chính thiết bị đã ghép đôi. Cần chữ ký cho phép gắn trình gỡ lỗi, app extension và LocalDevVPN hoạt động. Tệp ghép đôi nằm trong vùng được bảo vệ trên thiết bị và không đưa vào backup. CI chỉ build mã và không cần tệp ghép đôi.
