#!/bin/bash
# rec.sh scene ; -> /tmp/promo/raw/scene.avi
mkdir -p /tmp/promo/raw; n=$1
HOME=$(mktemp -d) timeout 280 xvfb-run -a -s "-screen 0 1920x1080x24" /opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path /tmp/promo/gd --script /tmp/promo/rec.gd --write-movie /tmp/promo/raw/$n.avi --fixed-fps 60 -- $n > /tmp/promo/raw/$n.log 2>&1
grep -m3 "SCRIPT ERROR" -A1 /tmp/promo/raw/$n.log; grep "Done rec" /tmp/promo/raw/$n.log
