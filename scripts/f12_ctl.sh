#!/usr/bin/env bash
# Dieu khien phim F1 (keyCode 131) va F2 (keyCode 132) qua ADB (khong can khoi dong lai).
# Module F1/F2 Custom Shortcut (f12_remap) phai duoc cai va dang bat trong Magisk.
#
# Cach dung:
#   ./f12_ctl.sh list                 # Xem cau hinh F1/F2 hien tai
#   ./f12_ctl.sh f1 <ten_goi|bi_danh> # Dat app cho F1
#   ./f12_ctl.sh f2 <ten_goi|bi_danh> # Dat app cho F2
#   ./f12_ctl.sh reset                # Ve mac dinh (F1=Fossify Contacts, F2=Fossify Messages)
#
# Tuy chon: ANDROID_SERIAL=<serial> ./f12_ctl.sh ...
# Gia tri dac biet: none = tat han phim do.

set -euo pipefail
ADB=(adb)
if [ -n "${ANDROID_SERIAL:-}" ]; then
  ADB=(adb -s "$ANDROID_SERIAL")
fi

resolve_pkg() {
  case "$1" in
    none) echo "none" ;;
    contacts|danhbadienthoai) echo "org.fossify.contacts" ;;
    messages|sms|tin_nhan) echo "org.fossify.messages" ;;
    phone|dialer|goi) echo "org.fossify.phone" ;;
    music|nhac) echo "org.fossify.musicplayer" ;;
    gallery|anh) echo "org.fossify.gallery" ;;
    files|file) echo "org.fossify.filemanager" ;;
    docs|documents) echo "org.fossify.documents" ;;
    firefox|web|browser) echo "org.mozilla.firefox" ;;
    fdroid) echo "org.fdroid.fdroid" ;;
    tailscale) echo "com.tailscale.ipn" ;;
    fluffychat|chat) echo "chat.fluffy.fluffychat" ;;
    tt9) echo "io.github.sspanak.tt9" ;;
    noutube|youtube) echo "jp.nonbili.noutube" ;;
    camera|may_anh) echo "com.mediatek.camera" ;;
    settings|cai_dat) echo "com.android.settings" ;;
    calculator|may_tinh) echo "com.android.calculator2" ;;
    alarm|clock|dong_ho) echo "com.android.deskclock" ;;
    *) echo "$1" ;;
  esac
}

cmd="${1:-help}"

case "$cmd" in
  list)
    f1="$("${ADB[@]}" shell settings get global f1_pkg | tr -d '\r')"
    f2="$("${ADB[@]}" shell settings get global f2_pkg | tr -d '\r')"
    [ "$f1" = "null" ] || [ -z "$f1" ] && f1="(mac dinh) org.fossify.contacts"
    [ "$f2" = "null" ] || [ -z "$f2" ] && f2="(mac dinh) org.fossify.messages"
    echo "F1 (keyCode 131): $f1"
    echo "F2 (keyCode 132): $f2"
    echo "F3 (keyCode 133): giu nguyen cai dat tuy chon mac dinh cua may"
    ;;
  f1)
    [ $# -lt 2 ] && { echo "Thieu ten goi/bi danh cho F1. Chay: $0 help"; exit 1; }
    pkg="$(resolve_pkg "$2")"
    "${ADB[@]}" shell settings put global f1_pkg "$pkg"
    echo "Da dat F1 -> $pkg (co hieu luc ngay)"
    ;;
  f2)
    [ $# -lt 2 ] && { echo "Thieu ten goi/bi danh cho F2. Chay: $0 help"; exit 1; }
    pkg="$(resolve_pkg "$2")"
    "${ADB[@]}" shell settings put global f2_pkg "$pkg"
    echo "Da dat F2 -> $pkg (co hieu luc ngay)"
    ;;
  reset)
    "${ADB[@]}" shell settings delete global f1_pkg >/dev/null
    "${ADB[@]}" shell settings delete global f2_pkg >/dev/null
    echo "Da reset: F1=org.fossify.contacts, F2=org.fossify.messages"
    ;;
  help|*)
    sed -n '2,15p' "$0"
    ;;
esac
