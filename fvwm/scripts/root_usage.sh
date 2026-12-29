#!/bin/sh

# 根分区已用空间百分比
LC_ALL=C df --output=pcent / 2>/dev/null | awk '
    BEGIN { usage = "--" }
    NR == 2 && $1 ~ /^[0-9]+%$/ { usage = $1 }
    END { print "/:", usage }
'
