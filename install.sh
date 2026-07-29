#!/bin/bash
#
# install.sh - Installation script for QNAP TS-453A LCD service on FnOS
#
# This script installs the LCD control files and sets up the systemd service.
# Must be run as root.
#
# Usage: sudo ./install.sh
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Installation paths
INSTALL_DIR="/opt/qnap-lcd"
SERVICE_DIR="/etc/systemd/system"
LOG_DIR="/var/log"

# Script directory (where this install script is located)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "=============================================="
echo " QNAP TS-453A LCD Service Installer for FnOS"
echo "=============================================="
echo ""

# Check if running as root
if [[ "$(id -u)" -ne 0 ]]; then
    echo -e "${RED}Error: This script must be run as root${NC}"
    echo "Please run: sudo $0"
    exit 1
fi

# Step 1: Check for ksh
echo -e "${YELLOW}[1/7] Checking for ksh...${NC}"
if command -v ksh >/dev/null 2>&1; then
    echo -e "${GREEN}  ksh found: $(which ksh)${NC}"
elif command -v mksh >/dev/null 2>&1; then
    echo -e "${GREEN}  mksh found: $(which mksh)${NC}"
    echo -e "${YELLOW}  Note: mksh is compatible but you may want to install ksh${NC}"
else
    echo -e "${YELLOW}  ksh not found. Attempting to install...${NC}"
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update && apt-get install -y ksh
    elif command -v opkg >/dev/null 2>&1; then
        opkg update && opkg install mksh
    elif command -v yum >/dev/null 2>&1; then
        yum install -y ksh
    else
        echo -e "${RED}  Error: Cannot install ksh automatically.${NC}"
        echo -e "${RED}  Please install ksh or mksh manually before continuing.${NC}"
        exit 1
    fi
fi

# Step 2: Check serial port
echo -e "${YELLOW}[2/7] Checking serial port...${NC}"
if [[ -c /dev/ttyS1 ]]; then
    echo -e "${GREEN}  /dev/ttyS1 found${NC}"
else
    echo -e "${YELLOW}  Warning: /dev/ttyS1 not found.${NC}"
    echo -e "${YELLOW}  The LCD device may be at a different path on your system.${NC}"
    echo -e "${YELLOW}  You may need to adjust LCD_DEV in lcd-control.ksh${NC}"
fi

# Step 3: Create installation directory
echo -e "${YELLOW}[3/7] Creating installation directory...${NC}"
mkdir -p "${INSTALL_DIR}"
echo -e "${GREEN}  Created ${INSTALL_DIR}${NC}"

# Step 4: Copy files
echo -e "${YELLOW}[4/7] Installing files...${NC}"
cp -f "${SCRIPT_DIR}/src/lcd-control.ksh" "${INSTALL_DIR}/"
cp -f "${SCRIPT_DIR}/src/_lcd-functions.ksh" "${INSTALL_DIR}/"
cp -f "${SCRIPT_DIR}/src/lcd_preinit.sh" "${INSTALL_DIR}/"
cp -f "${SCRIPT_DIR}/src/lcd_postinit.sh" "${INSTALL_DIR}/"
cp -f "${SCRIPT_DIR}/src/lcd_shutdown.sh" "${INSTALL_DIR}/"

# Set executable permissions
chmod 755 "${INSTALL_DIR}/lcd-control.ksh"
chmod 755 "${INSTALL_DIR}/_lcd-functions.ksh"
chmod 755 "${INSTALL_DIR}/lcd_preinit.sh"
chmod 755 "${INSTALL_DIR}/lcd_postinit.sh"
chmod 755 "${INSTALL_DIR}/lcd_shutdown.sh"

echo -e "${GREEN}  Files installed to ${INSTALL_DIR}${NC}"

# Step 5: Create log directory
echo -e "${YELLOW}[5/7] Setting up logging...${NC}"
touch "${LOG_DIR}/qnap-lcd.log.$(date +%Y%m%d)" 2>/dev/null || true
echo -e "${GREEN}  Log file: ${LOG_DIR}/qnap-lcd.log${NC}"

# Step 6: Install systemd service
echo -e "${YELLOW}[6/7] Installing systemd service...${NC}"
if [[ -d "${SERVICE_DIR}" ]]; then
    cp -f "${SCRIPT_DIR}/systemd/qnap-lcd.service" "${SERVICE_DIR}/"
    systemctl daemon-reload
    echo -e "${GREEN}  Service file installed${NC}"
else
    echo -e "${YELLOW}  Warning: systemd service directory not found.${NC}"
    echo -e "${YELLOW}  You may need to manually set up the service.${NC}"
fi

# Step 7: Enable and start service (optional)
echo -e "${YELLOW}[7/7] Service setup${NC}"
echo ""
echo "To enable the service to start on boot:"
echo "  sudo systemctl enable qnap-lcd"
echo ""
echo "To start the service now:"
echo "  sudo systemctl start qnap-lcd"
echo ""
echo "To check service status:"
echo "  sudo systemctl status qnap-lcd"
echo ""
echo "To view logs:"
echo "  sudo journalctl -u qnap-lcd -f"
echo "  or"
echo "  tail -f /var/log/qnap-lcd.log"
echo ""

echo -e "${GREEN}=============================================="
echo " Installation Complete!"
echo "==============================================${NC}"
echo ""
echo "Files installed:"
echo "  ${INSTALL_DIR}/lcd-control.ksh    - Main LCD control script"
echo "  ${INSTALL_DIR}/_lcd-functions.ksh - System info functions"
echo "  ${INSTALL_DIR}/lcd_preinit.sh     - Boot message script"
echo "  ${INSTALL_DIR}/lcd_postinit.sh    - Startup complete script"
echo "  ${INSTALL_DIR}/lcd_shutdown.sh    - Shutdown message script"
echo ""
echo "Configuration:"
echo "  Edit ${INSTALL_DIR}/lcd-control.ksh to adjust:"
echo "    - LCD_DEV (serial port, default: /dev/ttyS1)"
echo "    - LCD_TIMEOUT (backlight timeout, default: 300s)"
echo "    - MSG_TIMEOUT (message cycle time, default: 5s)"
echo "    - INP_TIMEOUT (data refresh time, default: 60s)"
echo ""
echo "  Edit ${INSTALL_DIR}/_lcd-functions.ksh to customize:"
echo "    - Which system info is displayed"
echo "    - Display format and order"
echo ""