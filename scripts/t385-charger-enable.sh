#!/bin/sh
# Pull SM-T385 SM5703 nCHGEN (TLMM GPIO 129) LOW to enable hardware charging
# and notify UPower whenever charger/battery state changes.
gpioset --mode=signal gpiochip0 129=0 &
GPID=$!
trap 'kill $GPID 2>/dev/null || true; exit 0' TERM INT

PREV=""
while kill -0 "$GPID" 2>/dev/null; do
    CUR="$(cat /sys/class/power_supply/sm5703-charger/online 2>/dev/null):$(cat /sys/class/power_supply/sm5703-battery/status 2>/dev/null)"
    if [ "$CUR" != "$PREV" ]; then
        udevadm trigger --subsystem-match=power_supply 2>/dev/null || true
        PREV="$CUR"
    fi
    sleep 2
done
