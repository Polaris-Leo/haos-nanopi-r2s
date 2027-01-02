#!/bin/bash
set -eu
# Arguments: U-Boot control DTB and Linux DTB
for tree in "$1" "$2"; do
    echo "$(fdtget "$tree" / compatible)"
    test "$(fdtget "$tree" /mmc@ff520000 status)" = disabled
    test "$(fdtget "$tree" /mmc@ff500000 status)" = okay
    test "$(fdtget "$tree" / compatible | cut -d" " -f1)" = friendlyarm,nanopi-r2s
done
test "$(fdtget "$1" /config bootdelay)" = 5
test "$(fdtget "$1" /aliases mmc1)" = /mmc@ff500000
test "$(fdtget "$1" /chosen u-boot,spl-boot-order)" = /mmc@ff500000
test "$(fdtget "$2" /aliases mmc0)" = /mmc@ff500000
for path in /ethernet@ff540000 /usb@ff600000; do
    test "$(fdtget "$2" "$path" status)" = okay
done
test "$(fdtget "$2" /usb@ff600000/device@2 compatible)" = usbbda,8153
echo 'PASS control, SD, eMMC off, GMAC + USB RTL8153'

test "$(fdtget "$2" /leds/led-1 linux,default-trigger)" = heartbeat
test "$(fdtget "$2" /leds/led-1 label)" = nanopi-r2s:red:sys
test "$(fdtget "$2" /leds/led-0 label)" = nanopi-r2s:green:lan
test "$(fdtget "$2" /leds/led-2 label)" = nanopi-r2s:green:wan
