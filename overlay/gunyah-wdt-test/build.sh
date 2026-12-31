#!/usr/bin/bash
# TEST ONLY: the module for the kernel of the test image, checked against a module of that kernel (/ref.ko).
set -euxo pipefail
V=7.2.6
curl -fsSL "https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-$V.tar.xz" | tar -xJ -C /
cd "/linux-$V"
patch -p1 -F0 -s < /m/tools-types.patch
cp /m/config .config
make ARCH=arm64 olddefconfig >/dev/null
diff /m/config .config || true
make ARCH=arm64 -j"$(nproc)" modules_prepare >/dev/null
make ARCH=arm64 M=/m KBUILD_MODPOST_WARN=1 modules
size() { readelf -SW "$1" | awk '/ \.gnu\.linkonce\.this_module/ {for (i = 1; i < NF; i++) if ($i == "PROGBITS") print $(i + 3)}'; }
modinfo /m/gunyah_wdt_reg.ko
[ "$(modinfo -F vermagic /m/gunyah_wdt_reg.ko)" = "$(modinfo -F vermagic /ref.ko)" ]
[ -n "$(size /ref.ko)" ] && [ "$(size /m/gunyah_wdt_reg.ko)" = "$(size /ref.ko)" ]
