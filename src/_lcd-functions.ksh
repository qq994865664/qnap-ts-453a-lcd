#!/usr/bin/env ksh
#
# function library for lcd-control, version 0.3-fnos
# original author Dirk Brenken (dibdot@gmail.com)
# modified by Justin Duplessis (drfoliberg@gmail.com)
# adapted for QNAP TS-453A on FnOS
#
#   LICENSE
#   ============
#   QnapFreeLcd Copyright (C) 2014 Dirk Brenken and Justin Duplessis
#
#   This program is free software: you can redistribute it and/or modify
#   it under the terms of the GNU General Public License as published by
#   the Free Software Foundation, either version 3 of the License, or
#   any later version.
#
#   This program is distributed in the hope that it will be useful,
#   but WITHOUT ANY WARRANTY; without even the implied warranty of
#   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#   GNU General Public License for more details.
#
#   You should have received a copy of the GNU General Public License
#   along with this program. If not, see <http://www.gnu.org/licenses/>.
#
# GET STARTED
# ============
# This is a helper script to gather and prepare system information for a
# QNAP TS-453A box with 2x16 LCD display running FnOS.
# It will be automatically sourced by lcd-control.ksh during runtime as input.
# All query results have to fill up the "ROW" array and increment the array index accordingly.
# Please make sure, that the result sets match your LCD dimensions/rows,
# For most QNAP boxes every single result set should consist of two rows.
#
# CHANGELOG
# ==========
# version 0.1: initial test release
# version 0.2: added usable functions for out-of-box usage
# version 0.3-fnos: adapted for FnOS (Linux-based)
#   - Changed from FreeBSD commands to Linux equivalents
#   - Support btrfs/ext4/mdadm (FnOS storage)
#   - Use Linux-compatible system info commands
#   - Added memory info display
#   - Added network interface detection for Linux
#

# enable shell debug mode
#
#set -x

# treats unset variables as an error
#
set -u

# reset pre-defined message array
#
set -A ROW

#-------------------------------------------------------------------------------
# 1. network
# get host and ip address
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# query
HOST="$(hostname -s 2>/dev/null || hostname)"
# get primary IP address (exclude loopback)
# use awk instead of grep -oP for better portability (PCRE not always available)
IP=$(ip -4 addr show 2>/dev/null | awk '/inet /{print $2}' | cut -d'/' -f1 | grep -v '127.0.0' | head -1)
if [[ -z "${IP}" ]]
then
    # fallback to ifconfig if ip command not available
    IP=$(ifconfig 2>/dev/null | grep "inet " | grep -v '127.0.0' | awk '{print $2}' | head -1)
fi
if [[ -z "${IP}" ]]
then
    IP="No IP"
fi
# result
ROW[${INDEX}]="${HOST}"
(( INDEX ++ ))
ROW[${INDEX}]="${IP}"

#-------------------------------------------------------------------------------
# 2. os/kernel
# get kernel and OS information
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# query - detect FnOS or other Linux
OS_LINE="Linux"
if [[ -f /etc/os-release ]]
then
    OS_NAME=$(grep ^ID= /etc/os-release 2>/dev/null | cut -d'"' -f2)
    OS_VERSION=$(grep ^VERSION_ID= /etc/os-release 2>/dev/null | cut -d'"' -f2)
    if [[ -n "${OS_NAME}" ]]
    then
        OS_LINE="${OS_NAME}"
        if [[ -n "${OS_VERSION}" ]]
        then
            OS_LINE="${OS_NAME} ${OS_VERSION}"
        fi
    fi
elif [[ -f /etc/lsb-release ]]
then
    OS_LINE=$(grep -i DISTRIB_DESCRIPTION /etc/lsb-release 2>/dev/null | cut -d'"' -f2)
elif [[ -f /etc/fn_release ]]
then
    OS_LINE="FnOS"
fi
# kernel info
KERNEL=$(uname -r)
# result - truncate to fit 16 chars
if (( ${#OS_LINE} > 16 ))
then
    OS_LINE="${OS_LINE:0:16}"
fi
ROW[${INDEX}]="${OS_LINE}"
(( INDEX ++ ))
ROW[${INDEX}]="${KERNEL}"

#-------------------------------------------------------------------------------
# 3. CPU load
# get current cpu load
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# query
LOAD_AVG=$(cat /proc/loadavg 2>/dev/null | cut -d " " -f 1,2,3)
if [[ -z "${LOAD_AVG}" ]]
then
    LOAD_AVG="N/A"
fi
# result
ROW[${INDEX}]="Load Average"
(( INDEX ++ ))
ROW[${INDEX}]="${LOAD_AVG}"

#-------------------------------------------------------------------------------
# 4. Memory info
# get memory usage
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# query
MEM_INFO=$(free -m 2>/dev/null | grep "^Mem:")
if [[ -n "${MEM_INFO}" ]]
then
    MEM_TOTAL=$(echo "${MEM_INFO}" | awk '{print $2}')
    MEM_USED=$(echo "${MEM_INFO}" | awk '{print $3}')
    MEM_PERCENT=""
    if (( MEM_TOTAL > 0 ))
    then
        MEM_PERCENT=$(( MEM_USED * 100 / MEM_TOTAL ))
    fi
    ROW[${INDEX}]="Mem: ${MEM_USED}M/${MEM_TOTAL}M"
    (( INDEX ++ ))
    ROW[${INDEX}]="Usage: ${MEM_PERCENT}%"
else
    ROW[${INDEX}]="Memory Info"
    (( INDEX ++ ))
    ROW[${INDEX}]="N/A"
fi

#-------------------------------------------------------------------------------
# 5. root disk space
# get volume/space information
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# query - support btrfs, ext4, ext3 and other filesystems
df -hlT 2>/dev/null |\
egrep "^/dev.*(btrfs|ext3|ext4|xfs)" |\
sort -k7 |\
while read device type space used free percent mount
do
    # result
    ROW[${INDEX}]="${mount} ${type}"
    (( INDEX ++ ))
    ROW[${INDEX}]="U:${used} F:${free} ${percent}"
    (( INDEX ++ ))
done

#-------------------------------------------------------------------------------
# 6. Pool info (mdadm / btrfs)
# detect which is installed and how many pools are present
#-------------------------------------------------------------------------------
#
MDADM_POOLS=0
BTRFS_POOLS=0

# detect mdadm arrays
if command -v mdadm >/dev/null 2>&1
then
    MDADM_POOLS=$(ls -1 /dev/md[0-9]* 2>/dev/null | egrep '/dev/md[0-9]+$' | wc -l)
fi

# detect btrfs filesystems
if command -v btrfs >/dev/null 2>&1
then
    BTRFS_POOLS=$(btrfs filesystem show 2>/dev/null | grep -c "Label:" 2>/dev/null)
fi

#-------------------------------------------------------------------------------
# 6.1 mdadm info
# get mdadm raid info
#-------------------------------------------------------------------------------
#
if (( MDADM_POOLS > 0 ))
then
    for ARRAY in $(ls -1 /dev/md[0-9]* 2>/dev/null | egrep '/dev/md[0-9]+$')
    do
        INDEX=${#ROW[@]}
        # query
        MDADM_INFO=$(mdadm -D "${ARRAY}" 2>/dev/null)
        R_LEVEL=$(echo "${MDADM_INFO}" | grep -o "raid[0-9].*" 2>/dev/null | head -1)
        R_STATE=$(echo "${MDADM_INFO}" | grep "State :" 2>/dev/null | sed 's/.*State : //' | head -1)
        R_DEVICES=$(echo "${MDADM_INFO}" | grep -c "Active sync" 2>/dev/null)
        TOTAL_DEVICES=$(echo "${MDADM_INFO}" | grep "Total Devices" 2>/dev/null | awk '{print $NF}')
        # result
        ARRAY_NAME=$(echo "${ARRAY}" | cut -d "/" -f 3)
        ROW[${INDEX}]="${ARRAY_NAME}: ${R_LEVEL}"
        (( INDEX ++ ))
        if [[ -n "${R_STATE}" ]]
        then
            ROW[${INDEX}]="State:${R_STATE}"
        else
            ROW[${INDEX}]="Devs:${R_DEVICES}/${TOTAL_DEVICES}"
        fi
        (( INDEX ++ ))
    done
fi

#-------------------------------------------------------------------------------
# 6.2 btrfs info
# get btrfs filesystem info
#-------------------------------------------------------------------------------
#
if (( BTRFS_POOLS > 0 ))
then
    INDEX=${#ROW[@]}
    BTRFS_DF=$(btrfs filesystem df / 2>/dev/null | head -2)
    if [[ -n "${BTRFS_DF}" ]]
    then
        ROW[${INDEX}]="Btrfs Info"
        (( INDEX ++ ))
        # Show first line of btrfs df info (truncated to 16 chars)
        BTRFS_LINE1=$(echo "${BTRFS_DF}" | head -1 | cut -c1-16)
        ROW[${INDEX}]="${BTRFS_LINE1}"
        (( INDEX ++ ))
    fi
fi

#-------------------------------------------------------------------------------
# 7. HDD temps
# get hdd temperature
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# detect available temperature tools
DEVICES=""
DRIVE_TEMPS=""

# Try smartctl first (most reliable)
if command -v smartctl >/dev/null 2>&1
then
    # Find all disk devices
    DEVICES=$(ls /dev/sd[a-z] 2>/dev/null | head -8)
    if [[ -n "${DEVICES}" ]]
    then
        for DEV in ${DEVICES}
        do
            TEMP=$(smartctl -A "${DEV}" 2>/dev/null | grep -i "Temperature_Celsius\|Airflow_Temperature_Ce\|Temperature_Internal" | awk '{print $NF}' | head -1)
            if [[ -n "${TEMP}" ]]
            then
                if [[ -n "${DRIVE_TEMPS}" ]]
                then
                    DRIVE_TEMPS="${DRIVE_TEMPS} ${TEMP}"
                else
                    DRIVE_TEMPS="${TEMP}"
                fi
            fi
        done
    fi
fi

# Try hddtemp as fallback
if [[ -z "${DRIVE_TEMPS}" ]] && command -v hddtemp >/dev/null 2>&1
then
    DEVICES=$(ls /dev/sd[a-z] 2>/dev/null | head -8)
    if [[ -n "${DEVICES}" ]]
    then
        DRIVE_TEMPS=$(hddtemp -n ${DEVICES} 2>/dev/null | tr '\n' ' ' | sed 's/ $//')
    fi
fi

# result
if [[ -n "${DRIVE_TEMPS}" ]]
then
    TEMP_MAX=$(echo "${DRIVE_TEMPS}" | tr ' ' '\n' | sort -n | tail -1)
    TEMP_MIN=$(echo "${DRIVE_TEMPS}" | tr ' ' '\n' | sort -n | head -1)
    ROW[${INDEX}]="Drive Temp"
    (( INDEX ++ ))
    ROW[${INDEX}]="Min:${TEMP_MIN}C Max:${TEMP_MAX}C"
else
    ROW[${INDEX}]="Drive Temp"
    (( INDEX ++ ))
    ROW[${INDEX}]="N/A"
fi

#-------------------------------------------------------------------------------
# 8. Uptime
# display uptime
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# query
UPTIME_STR=$(uptime 2>/dev/null)
if [[ -n "${UPTIME_STR}" ]]
then
    # Extract uptime - handle different formats
    UP_TIME=$(echo "${UPTIME_STR}" | sed 's/.*up //' | sed 's/,.*load.*//' | sed 's/^[[:space:]]*//' | cut -c1-14)
else
    UP_TIME="N/A"
fi
# result
ROW[${INDEX}]="Uptime"
(( INDEX ++ ))
ROW[${INDEX}]="${UP_TIME}"

#-------------------------------------------------------------------------------
# 9. Last update
# display the data update time
#-------------------------------------------------------------------------------
#
# get current index count as start value
INDEX=${#ROW[@]}
# result
ROW[${INDEX}]="Last Updated"
(( INDEX ++ ))
ROW[${INDEX}]=$(date +"%H:%M %D")