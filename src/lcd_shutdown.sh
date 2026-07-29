#!/bin/sh
#
# lcd_shutdown.sh - Display "Shutting Down" message during shutdown
# For QNAP TS-453A on FnOS
#
# This script should be run during system shutdown to display
# a shutdown message on the LCD panel.
#
# Usage: Place in /opt/qnap-lcd/ and call from systemd service
#        ExecStop or add to shutdown scripts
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
printf '\115\014\001 Shutting Down...' > /dev/ttyS1 2>/dev/null

# Keep display on for a while during shutdown
sleep 10

# Turn off display backlight
printf '\115\136\000' > /dev/ttyS1 2>/dev/null