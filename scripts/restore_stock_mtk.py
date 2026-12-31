#!/usr/bin/env python3
"""
Restore stock boot/vbmeta (and optionally boot_para) on ALT MIVE Style Folder 1 (AT-M120)
via mtkclient when stuck in Android Recovery ("Can't load Android system").

Requirements:
  - mtkclient installed in the active Python environment (https://github.com/bkerler/mtkclient)
  - USB access / udev rules configured for MediaTek Preloader (0e8d:2000)

Usage:
  python3 -u restore_stock_mtk.py --boot boot_stock.img --vbmeta vbmeta.img
  python3 -u restore_stock_mtk.py --boot boot_stock.img --vbmeta vbmeta.img --boot-para boot_para_before.img
  python3 -u restore_stock_mtk.py --boot boot_stock.img --vbmeta vbmeta.img --keep-metadata
"""

import argparse
import os
import sys
import time


def parse_args():
    p = argparse.ArgumentParser(description="Restore stock partitions on AT-M120 via mtkclient")
    p.add_argument("--boot", required=True, help="Path to stock boot.img (32 MB, ANDROID! header)")
    p.add_argument("--vbmeta", required=True, help="Path to stock vbmeta.img (8 MB, AVB0 header)")
    p.add_argument("--boot-para", default=None, help="Optional path to original boot_para backup (1 MB)")
    p.add_argument(
        "--keep-metadata",
        action="store_true",
        help="Do NOT erase md_udc (/metadata) and cache (use only if userdata was not wiped)",
    )
    p.add_argument("--dry-run", action="store_true", help="Validate images and mtkclient arguments only")
    return p.parse_args()


def validate_images(boot_img: str, vbmeta_img: str, boot_para_img: str | None):
    if os.path.getsize(boot_img) != 33554432 or open(boot_img, "rb").read(8) != b"ANDROID!":
        raise SystemExit(f"Invalid boot image: {boot_img} (expected 33554432 bytes with ANDROID! header)")
    if os.path.getsize(vbmeta_img) != 8388608 or open(vbmeta_img, "rb").read(4) != b"AVB0":
        raise SystemExit(f"Invalid vbmeta image: {vbmeta_img} (expected 8388608 bytes with AVB0 header)")
    if boot_para_img is not None and os.path.getsize(boot_para_img) != 1048576:
        raise SystemExit(f"Invalid boot_para image: {boot_para_img} (expected 1048576 bytes)")


def main():
    args = parse_args()
    boot_img = os.path.abspath(args.boot)
    vbmeta_img = os.path.abspath(args.vbmeta)
    boot_para_img = os.path.abspath(args.boot_para) if args.boot_para else None

    for path in [boot_img, vbmeta_img] + ([boot_para_img] if boot_para_img else []):
        if " " in path:
            raise SystemExit(f"Path must not contain spaces for mtkclient multi mode: {path}")

    validate_images(boot_img, vbmeta_img, boot_para_img)

    cmds = [
        f"w boot {boot_img} --parttype user",
        f"w vbmeta {vbmeta_img} --parttype user",
    ]
    if boot_para_img:
        cmds.append(f"w boot_para {boot_para_img} --parttype user")
    cmds.append("e para --parttype user")
    if not args.keep_metadata:
        # On AT-M120 fstab.mt6761, /metadata is mounted from md_udc
        cmds.append("e md_udc --parttype user")
        cmds.append("e cache --parttype user")
    cmds.append("reset")

    multi_str = ";".join(cmds)

    import usb.core
    import mtkclient.Library.Port as mtk_port
    from mtkclient.mtk import main as mtk_main

    # Avoid infinite/zero USB timeouts during large writes
    _orig_ep_read = usb.core.Endpoint.read
    _orig_ep_write = usb.core.Endpoint.write

    def _safe_ep_read(self, size, timeout=None):
        return _orig_ep_read(self, size, timeout=15000 if timeout in (None, 0) else timeout)

    def _safe_ep_write(self, data, timeout=None):
        return _orig_ep_write(self, data, timeout=15000 if timeout in (None, 0) else timeout)

    usb.core.Endpoint.read = _safe_ep_read
    usb.core.Endpoint.write = _safe_ep_write

    # Faster polling (0.05s) to catch the brief ~2-3s MediaTek Preloader window
    def _fast_handshake(self, maxtries=None, loop=0):
        counter = 0
        while not self.cdc.connected:
            try:
                if maxtries is not None and counter == maxtries:
                    break
                counter += 1
                if self.cdc.connect() and self.run_handshake():
                    return True
                if loop == 10:
                    sys.stdout.write("\n")
                    self.info("Waiting for Preloader (0e8d:2000) / BROM...")
                if loop >= 40:
                    sys.stdout.write(".")
                    sys.stdout.flush()
                    loop = 11
                loop += 1
                time.sleep(0.05)
            except Exception as e:
                print(f"[warn] handshake error: {e}", flush=True)
                time.sleep(0.05)
        return False

    mtk_port.Port.handshake = _fast_handshake

    sys.argv = ["mtk", "multi", multi_str]
    print("mtkclient commands:", multi_str, flush=True)

    if args.dry_run:
        import logging
        import mtkclient.Library.mtk_main as mm
        from mtkclient.config.mtk_config import MtkConfig

        def fake_run(self, parser):
            cfg = MtkConfig(loglevel=logging.INFO)
            mm.ArgHandler(self.args, cfg)
            for rcmd in self.args.commands.split(";"):
                tokens = rcmd.split(" ")
                sub = parser.parse_args(tokens)
                mm.ArgHandler(sub, cfg)
                print("  OK:", sub.cmd, rcmd, flush=True)
            print("DRY_RUN_OK")
            sys.exit(0)

        mm.Main.run = fake_run

    mtk_main()


if __name__ == "__main__":
    main()
