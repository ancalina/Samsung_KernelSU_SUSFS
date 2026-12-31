#!/bin/bash
# Fails the build if the phone's stock modules could not load on this kernel.
# First-stage init stops the boot when a vendor_boot module is rejected.
# stock-module-crcs.txt: symbols that all vendor_boot, vendor_dlkm and system_dlkm
# modules of S918NKSS6DYG8 import from the kernel; regenerate it after a firmware update.
# ib_notifier_(un)register is left out: 2.3.0-r4 did not export it either, and input_booster_lkm
# (vendor_dlkm, not needed to boot) does not load on it.
# usage: check_boot.sh <vmlinux.symvers> <kernel config> <Image>
set -euo pipefail
symvers=$1 config=$2 image=$3 here=$(dirname "$0") bad=0

awk 'NR==FNR { crc[$2] = $1; next }
     !($2 in crc) { print "missing symbol: " $2; n++; next }
     crc[$2] != $1 { print "changed symbol: " $2 " " $1 " -> " crc[$2]; n++ }
     END { print FNR " module symbols checked, " n+0 " bad"; exit n > 0 || FNR < 3000 }' \
    "$symvers" "$here/stock-module-crcs.txt" || bad=1

# Stock modules have 250 Hz timeouts compiled in.
for line in CONFIG_HZ=250 CONFIG_MODVERSIONS=y CONFIG_KSU=y CONFIG_KSU_SUSFS=y; do
	grep -qx "$line" "$config" || { echo "kernel config lacks $line"; bad=1; }
done
grep -qa "ancal_splash: " "$image" || { echo "splash warning blanking is not built in"; bad=1; }

[ $bad = 0 ] && echo "boot check passed"
exit $bad
