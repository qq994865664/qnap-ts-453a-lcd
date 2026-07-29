#!/bin/sh
#
# lcd_preinit.sh - Display "System Booting" message during boot
# For QNAP TS-453A on FnOS
#
# This script should be run before the main lcd-control service starts
# to show a boot message on the LCD panel.
#
# Usage: Place in /opt/qnap-lcd/ and call from systemd service
#        or add to /etc/rc.local before lcd-control.ksh
#

NAME="$(hostname -s 2>/dev/null || hostname)"

# Configure serial port for LCD
stty -F /dev/ttyS1 1200 2>/dev/null

# Clear display
printf '\115\015' > /dev/ttyS1 2>/dev/null
sleep 0.5

# Turn on display backlight
printf '\115\136\001' > /dev/ttyS1 2>/dev/null
sleep 0.5

# Print hostname on line 1
printf '\115\014\000 %-16s' "$NAME" > /dev/ttyS1 2>/dev/null
sleep 0.2

# Print message on line 2
printf '\115\014\001 System Booting...' > /dev/ttyS1 2>/dev/null