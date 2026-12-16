#!/bin/sh
# Pull SM-T385 SM5703 nCHGEN (TLMM GPIO 129) LOW, raise input/charge limit to 1.0A
# (0x12 = 100mA + 18*50mA), and notify UPower whenever charger/battery state changes.
gpioset --mode=signal gpiochip0 129=0 &
GPID=$!
trap 'kill $GPID 2>/dev/null || true; exit 0' TERM INT

i2cset -f -y 7 0x49 0x0d 0x12 2>/dev/null || true
i2cset -f -y 7 0x49 0x0f 0x12 2>/dev/null || true

PREV=""
while kill -0 "$GPID" 2>/dev/null; do
    ONLINE=$(cat /sys/class/power_supply/sm5703-charger/online 2>/dev/null || echo 0)
    if [ "$ONLINE" = "1" ]; then
        i2cset -f -y 7 0x49 0x0d 0x12 2>/dev/null || true
        i2cset -f -y 7 0x49 0x0f 0x12 2>/dev/null || true
    fi
    CUR="${ONLINE}:$(cat /sys/class/power_supply/sm5703-battery/status 2>/dev/null)"
    if [ "$CUR" != "$PREV" ]; then
        udevadm trigger --subsystem-match=power_supply 2>/dev/null || true
        PREV="$CUR"
    fi
    sleep 2
done
