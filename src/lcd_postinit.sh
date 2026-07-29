#!/bin/sh
#
# lcd_postinit.sh - Display "Startup Complete" message after boot
# For QNAP TS-453A on FnOS
#
# This script is called after the system has finished booting
# to show a startup complete message before the main lcd-control
# service takes over the display.
#
# Usage: Place in /opt/qnap-lcd/ and call from systemd service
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
printf '\115\014\001 Startup Complete' > /dev/ttyS1 2>/dev/null

# Wait a moment before lcd-control takes over
sleep 3

# Turn off display (lcd-control will turn it back on)
printf '\115\136\000' > /dev/ttyS1 2>/dev/null