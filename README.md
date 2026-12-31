# ALT MIVE Style Folder 1 (AT-M120) — Root, Unbrick, Debloat & F1/F2 Remap Kit

Tài liệu và bộ công cụ tham khảo cho **ALT MIVE Style Folder 1 (`AT-M120`)** — điện thoại nắp gập chạy **MediaTek MT6761 (Helio A22)**, ARM32 (`armeabi-v7a`), **Android 12 Go Edition** (`SP1A.210812.016/20241200`).

> [!WARNING]
> Repo này **không chứa** file firmware gốc, `boot.img`, `services.jar` hay dữ liệu cá nhân. Mọi thao tác unlock bootloader, flash phân vùng hoặc cài Magisk module đều có rủi ro brick máy — luôn backup phân vùng gốc **từ chính máy của bạn** trước khi làm.

---

## Mục lục

- [1. Hướng dẫn Root an toàn (tránh lỗi `init_user0_failed`)](docs/ROOT_GUIDE.md)
- [2. Hướng dẫn cứu máy kẹt Android Recovery (`Can't load Android system`) bằng `mtkclient`](docs/UNBRICK_GUIDE.md)
- [3. Hướng dẫn remap phím cứng F1 / F2 & so sánh các cách làm](docs/REMAP_GUIDE.md)

---

## Câu hỏi thường gặp

### Có nhất thiết phải sửa ROM để remap phím F1 / F2 không?
**Không.** Quá trình trong repo này **không sửa phân vùng `/system` của ROM**, mà dùng **Magisk module (systemless)** để nạp đè tạm thời `/system/framework/services.jar` khi khởi động.

Trên AT-M120, phím **F1 (`keyCode 131`)** và **F2 (`keyCode 132`)** được hãng gắn cứng (hardcode) thẳng vào framework (`services.jar`) thay vì tôn trọng ứng dụng mặc định. Vì vậy:
- **App thường (không root)** dựa vào Accessibility đôi khi không chặn triệt để được việc mở ứng dụng mặc định trước, hoặc dễ bị hệ thống kill trên máy **2 GB RAM Android 12 Go**.
- **Hướng thay thế khi đã root (không cần patch `services.jar`):**
  1. **LSPosed (Zygisk) + Xposed Edge** — hook ở tầng framework khi máy chạy, dễ sống sót qua cập nhật OTA hơn.
  2. **Key Mapper (có thể dùng Accessibility / Shizuku / Root)** — mã nguồn mở (GitHub/F-Droid).
  3. **Sửa file `.kl` (keylayout) qua Magisk** — chỉ ánh xạ được sang hành động chuẩn của Android (`CAMERA`, `CONTACTS`, ...), không linh hoạt bằng `Settings.Global` theo tên package.

Chi tiết so sánh và cách dùng từng phương án có trong [docs/REMAP_GUIDE.md](docs/REMAP_GUIDE.md).

---

## Cấu trúc thư mục

```text
alt-mive-m120-kit/
├── README.md
├── LICENSE
├── .gitignore                  # Chặn push *.img, *.zip, recovery_backups_PRIVATE/
├── docs/
│   ├── ROOT_GUIDE.md           # Hướng dẫn root Magisk an toàn (KEEPFORCEENCRYPT=true)
│   ├── UNBRICK_GUIDE.md        # Chẩn đoán & cứu bootloop bằng mtkclient
│   └── REMAP_GUIDE.md          # Remap F1/F2 & so sánh Key Mapper / Button Mapper / Xposed Edge
├── scripts/
│   ├── f12_ctl.sh              # Đổi app cho F1/F2 qua ADB (hiệu lực ngay, không cần reboot)
│   ├── patch_boot_safe.sh      # Patch boot.img với KEEPVERITY=true + KEEPFORCEENCRYPT=true
│   └── restore_stock_mtk.py    # Mẫu script mtkclient khôi phục boot + vbmeta + xóa para/md_udc/cache
├── magisk_module_template/
│   ├── module.prop
│   └── customize.sh            # Tạo whiteout services.art để không đụng oat cũ
└── lists/
    ├── debloat_uninstall.txt   # 29 gói gỡ bằng `pm uninstall -k --user 0`
    └── packages_disabled.txt   # 7 gói vô hiệu hóa bằng `pm disable-user --user 0`
```

*(Thư mục backup cục bộ `recovery_backups_PRIVATE/` nếu có trên máy cá nhân đã được liệt kê trong `.gitignore` để không bao giờ vô tình đẩy lên GitHub.)*

---

## Lưu ý nhanh về an toàn

- Luôn giữ **`KEEPVERITY=true` và `KEEPFORCEENCRYPT=true`** khi patch `boot.img` trên Android 12 Go mã hóa FBEv2 (chi tiết tại [docs/ROOT_GUIDE.md](docs/ROOT_GUIDE.md)).
- **Không** khóa lại bootloader (`fastboot flashing lock`) khi đang chạy Magisk hoặc module systemless.
- **Không** dùng `boot.img` / `services.jar` của khác build number.
- Trước khi cập nhật OTA, hãy **tắt module `f12_remap`** trong Magisk để tránh bootloop.

---

## Credits & Acknowledgments

Tài liệu, quy trình cứu hộ và cấu trúc repository này được tổng hợp và biên soạn với sự hỗ trợ của AI:

- **Gemini / Antigravity (Google DeepMind):** Chẩn đoán nguyên nhân lỗi `Can't load Android system` (`init_user0_failed` do `KEEPFORCEENCRYPT=false`), xây dựng & chạy quy trình khôi phục stock qua `mtkclient`, patch lại `boot.img` an toàn với Magisk v31.1 (`KEEPVERITY=true`, `KEEPFORCEENCRYPT=true`), triển khai/kiểm chứng module `f12_remap`, thực hiện debloat/khôi phục file và biên soạn toàn bộ bộ tài liệu & repo GitHub này.
- **OpenCode:** Thực hiện bước backup phân vùng ban đầu, tạo bản patch `services.jar` cho phím F1/F2 (`f12_remap_magisk_module.zip`), viết script `f12_ctl.sh` và danh sách `debloat_uninstall.txt` / `packages_disabled.txt`.
- **Công cụ cộng đồng mã nguồn mở:** [Magisk](https://github.com/topjohnwu/Magisk), [mtkclient](https://github.com/bkerler/mtkclient), [Key Mapper](https://github.com/keymapperorg/KeyMapper).
