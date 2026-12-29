#!/bin/sh
# 输出供 FVWM PipeRead 读取的主屏信息或面板尺寸。
set -eu

# 仅切换主屏时 FVWM3 1.1.1 可能保留旧的 monitor.primary。
# 优先取 RandR 标星的主屏，未指定时取首个活动屏幕。
if [ "${1-}" = --monitor ]; then
    LC_ALL=C xrandr --listactivemonitors 2>/dev/null | awk '
        $1 ~ /^[0-9]+:$/ {
            name = $2
            sub(/^[+*]+/, "", name)
            geom = $3
            gsub(/\/[0-9]+/, "", geom)
            # 只允许屏幕名称和数字坐标进入 FVWM 命令。
            if (name !~ /^[A-Za-z0-9_.:-]+$/ || geom !~ /^[0-9]+x[0-9]+[+-][0-9]+[+-][0-9]+$/) next
            if (!screen || $2 ~ /\*/) screen = name " " geom " " (geom + 0)
        }
        END {
            if (!screen) screen = "$[monitor.primary] $[monitor.$[monitor.primary].width]x$[monitor.$[monitor.primary].height]+$[monitor.$[monitor.primary].x]+$[monitor.$[monitor.primary].y] $[monitor.$[monitor.primary].width]"
            print "UpdateMainPanel " screen
        }'
    exit
fi

width=${1-}
case $width in ''|*[!0-9]*) exit 1 ;; esac
[ "$width" -gt 0 ] || exit 1

if [ "$width" -ge 3840 ]; then
    height=36 font=8 unit=12
elif [ "$width" -ge 2560 ]; then
    height=32 font=7.5 unit=11
else
    height=28 font=7 unit=10
fi

# MainPanel 中有 11 个快捷按钮、4 个播放按钮和 10 个托盘槽位。
icon=$((height - 4))
tray=$((10 * height))
buttons=$(((11 + 4) * height))
space=$((width - buttons - tray - 10))

# 与各 FvwmScript 的文字列数一致，窄屏优先压缩文字区域。
clock_cols=25
meter_cols=$((10 + 12 + 8 + 22))  # CPU、内存、根分区、网速
song_cols=$((25 + 5))
columns=$((clock_cols + meter_cols + song_cols))
if [ "$space" -lt $((columns * unit + 6)) ]; then
    unit=$(((space - 6) / columns))
    [ "$unit" -gt 0 ] || unit=1
fi
clock=$((clock_cols * unit))
meter=$((meter_cols * unit))
song=$((song_cols * unit))
free=$((space - clock - meter - song))
[ "$free" -ge 6 ] || free=6

# 监控前、音乐前、托盘前的空白按 2:1:3 分配。
cat <<EOF
InfoStoreAdd panel_width $width
InfoStoreAdd panel_height $height
InfoStoreAdd panel_icon $icon
InfoStoreAdd fvwm_icon_size ${icon}x${icon}
InfoStoreAdd panel_args "$height $font $unit"
InfoStoreAdd clock_width $clock
InfoStoreAdd meter_width $meter
InfoStoreAdd song_width $song
InfoStoreAdd tray_width $tray
InfoStoreAdd meter_gap $((free / 3))
InfoStoreAdd music_gap $((free / 6))
EOF
