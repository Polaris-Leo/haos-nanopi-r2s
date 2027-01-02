#!/bin/bash
# Test renamed interfaces, misleading virtual/USB interfaces and link loss.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export R2S_SYS=$tmp/sys R2S_PROC=$tmp/proc
mkdir -p "$tmp/bin" "$R2S_PROC/net"
export PATH=$tmp/bin:$PATH
cat > "$tmp/bin/ip" <<'EOF'
#!/bin/sh
case " $* " in
    *" dev $TEST_IP "*) echo "2: $TEST_IP inet 192.0.2.2/24 scope global" ;;
esac
EOF
chmod +x "$tmp/bin/ip"
for name in red:sys green:lan green:wan; do
    dir=$R2S_SYS/class/leds/nanopi-r2s:$name
    mkdir -p "$dir"
    touch "$dir/trigger"
done
net=$R2S_SYS/class/net
mocknic() {
    dev=$R2S_SYS/devices/$2
    mkdir -p "$net/$1" "$dev" "$R2S_SYS/drivers/$3"
    ln -s "$dev" "$net/$1/device"
    ln -s "$R2S_SYS/drivers/$3" "$dev/driver"
    echo 1 > "$net/$1/carrier"
}
mocknic end0 ff540000.ethernet rk_gmac-dwmac
mocknic enx123456789abc ff600000.usb/xhci/2-1:1.0 r8152
mocknic wrong ff580000.usb/1-1:1.0 r8152
mocknic wlan0 ff600000.usb/xhci/2-2:1.0 wifi
red=$R2S_SYS/class/leds/nanopi-r2s:red:sys
check() {
    TEST_IP=$1 sh external/board/r2s-leds --once
    test "$(cat "$red/trigger")" = timer
    test "$(cat "$red/delay_on")" = "$2"
    test "$(cat "$red/delay_off")" = "$3"
}
touch "$R2S_PROC/net/tcp"
check wrong 125 125
check end0 500 500
echo '0: 00000000:1FBB 00000000:0000 0A' > "$R2S_PROC/net/tcp6"
check enx123456789abc 100 1900
echo 0 > "$net/enx123456789abc/carrier"
check enx123456789abc 125 125
for p in wan lan; do
    dir=$R2S_SYS/class/leds/nanopi-r2s:green:$p
    test "$(cat "$dir/trigger")" = netdev
    for a in link rx tx; do test "$(cat "$dir/$a")" = 1; done
    if [ "$p" = wan ]; then iface=end0; else iface=enx123456789abc; fi
    test "$(cat "$dir/device_name")" = "$iface"
done
echo "PASS simulated R2S port mapping and SYS timings"
