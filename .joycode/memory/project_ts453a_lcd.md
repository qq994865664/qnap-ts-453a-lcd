---
name: project_ts453a_lcd
description: QNAP TS-453A LCD driver project for FnOS integration
type: project
---

User has a QNAP TS-453A NAS running FnOS (飞牛系统) and needed LCD screen and button support.

**Why:** FnOS doesn't have LCD drivers, so the screen was unusable. User found two GitHub repos but neither worked fully on FnOS.

**How to apply:** When working on this project, remember:
- TS-453A uses A125 LCD controller via serial port /dev/ttyS1 at 1200 baud
- FnOS is Linux-based (not FreeBSD like TrueNAS), so stty uses -F flag and device is /dev/ttyS1
- Buttons send 'A' (UP) and 'B' (DOWN) characters via the serial port
- The project integrates code from elvisimprsntr/QnapFreeLCD (TS-453A tested), jdupl/QnapFreeLCD (Linux compatible), and stephenhouser/QnapLCD-Menu (menu concept)
- Files are installed to /opt/qnap-lcd/ with systemd service management