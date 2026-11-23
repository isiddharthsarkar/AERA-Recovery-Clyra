#!/system/bin/sh
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Clyra (ruan / dizi) Pre-ROM Flash Preparation Script
#

LOGMSG() {
    echo "I:$@" >> /tmp/recovery.log
}

do_prep() {
    local D=/data/cache/recovery/
    if [ ! -d "$D" ]; then
        LOGMSG "Creating $D ..."
        mkdir -p "$D"
    fi
}

LOGMSG "AERA Recovery: Running pre-ROM-flash script for Clyra..."
do_prep
exit 0
