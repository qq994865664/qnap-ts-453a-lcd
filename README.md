# QNAP TS-453A LCD Service for FnOS

在威联通 TS-453A NAS 上运行 FnOS（飞牛系统）时，驱动 LCD 屏幕和按钮的解决方案。

## 项目来源

本项目整合了以下三个仓库的代码：

1. **[elvisimprsntr/QnapFreeLCD](https://github.com/elvisimprsntr/QnapFreeLCD)** - 在 TS-453A 上测试过的 LCD 控制代码，但仅支持 TrueNAS CORE（FreeBSD）
2. **[jdupl/QnapFreeLCD](https://github.com/jdupl/QnapFreeLCD)** - 支持 Linux/Debian 的 LCD 控制代码，按钮功能可用
3. **[stephenhouser/QnapLCD-Menu](https://github.com/stephenhouser/QnapLCD-Menu)** - Python 实现的菜单导航功能参考

## 主要改动

从 elvisimprsntr 版本（TS-453A 测试版）适配到 FnOS（Linux）的关键改动：

| 项目 | TrueNAS CORE (原版) | FnOS (本版) |
|------|---------------------|-------------|
| LCD 设备 | `/dev/cuau1` (FreeBSD) | `/dev/ttyS1` (Linux) |
| stty 参数 | `-f` (FreeBSD) | `-F` (Linux) |
| Shell 解释器 | `/usr/local/bin/ksh93` | `/usr/bin/env ksh` |
| 系统信息 | TrueNAS 专用命令 | Linux 通用命令 |
| 存储检测 | ZFS only | btrfs/ext4/mdadm |
| 温度检测 | smartctl (FreeBSD) | smartctl/hddtemp (Linux) |
| 服务管理 | rc.local | systemd |

## 功能特性

- 在 LCD 屏幕上自动循环显示系统信息
- 通过前面板按钮手动导航（UP/DOWN）
- 按钮唤醒背光功能
- LCD 背光超时自动关闭
- 显示信息包括：
  - 主机名和 IP 地址
  - 操作系统和内核版本
  - CPU 负载
  - 内存使用情况
  - 磁盘空间
  - RAID 阵列状态（mdadm）
  - Btrfs 文件系统信息
  - 硬盘温度
  - 系统运行时间
- 开机/关机时显示状态消息
- 作为 systemd 服务运行

## 前置要求

- QNAP TS-453A NAS
- FnOS（飞牛系统）或其他 Linux 发行版
- ksh 或 mksh（KornShell）
- 对 `/dev/ttyS1` 的读写权限

### 安装 ksh

```bash
# Debian/Ubuntu
apt-get install ksh

# 或使用 mksh（更轻量）
apt-get install mksh

# OpenWrt/Entware
opkg install mksh
```

### 可选工具

```bash
# 硬盘温度检测（推荐）
apt-get install smartmontools

# 或使用 hddtemp
apt-get install hddtemp
```

## 安装

### 自动安装

```bash
# 克隆仓库
git clone https://github.com/<your-username>/ts-453a-lcd.git
cd ts-453a-lcd

# 运行安装脚本
sudo ./install.sh
```

### 手动安装

```bash
# 1. 创建安装目录
sudo mkdir -p /opt/qnap-lcd

# 2. 复制文件
sudo cp src/*.ksh src/*.sh /opt/qnap-lcd/

# 3. 设置权限
sudo chmod 755 /opt/qnap-lcd/*.ksh /opt/qnap-lcd/*.sh

# 4. 安装 systemd 服务
sudo cp systemd/qnap-lcd.service /etc/systemd/system/
sudo systemctl daemon-reload

# 5. 启用并启动服务
sudo systemctl enable qnap-lcd
sudo systemctl start qnap-lcd
```

## 使用

### 服务管理

```bash
# 启动服务
sudo systemctl start qnap-lcd

# 停止服务
sudo systemctl stop qnap-lcd

# 重启服务
sudo systemctl restart qnap-lcd

# 查看状态
sudo systemctl status qnap-lcd

# 查看日志
sudo journalctl -u qnap-lcd -f

# 或查看日志文件
tail -f /var/log/qnap-lcd.log
```

### 按钮操作

- **UP 按钮**：向上翻页（显示上一条信息）
- **DOWN 按钮**：向下翻页（显示下一条信息）
- 背光关闭后按任意按钮可唤醒背光

### 手动运行（调试用）

```bash
# 前台运行（查看输出）
sudo /opt/qnap-lcd/lcd-control.ksh

# 后台运行
sudo /opt/qnap-lcd/lcd-control.ksh &
```

## 配置

### 主控脚本配置 (`lcd-control.ksh`)

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `LCD_DEV` | `/dev/ttyS1` | LCD 串口设备 |
| `LCD_BAUD` | `1200` | 波特率 |
| `LCD_MAXROW` | `2` | LCD 行数 |
| `LCD_MAXCOL` | `16` | LCD 列数 |
| `LCD_TIMEOUT` | `300` | 背光超时（秒），0=不关闭 |
| `MSG_TIMEOUT` | `5` | 信息切换间隔（秒），0=不自动切换 |
| `INP_TIMEOUT` | `60` | 数据刷新间隔（秒），0=不自动刷新 |
| `INP_DIR` | `/opt/qnap-lcd` | 函数库目录 |
| `LOG_DIR` | `/var/log` | 日志目录 |

### 信息显示配置 (`_lcd-functions.ksh`)

编辑此文件可以自定义显示的系统信息。每个信息块由两行组成（匹配 LCD 的 2 行显示）。

## 文件说明

```
ts-453a-lcd/
├── src/
│   ├── lcd-control.ksh      # 主控脚本 - LCD显示和按钮处理
│   ├── _lcd-functions.ksh   # 函数库 - 系统信息采集
│   ├── lcd_preinit.sh       # 开机显示脚本
│   ├── lcd_postinit.sh      # 启动完成显示脚本
│   └── lcd_shutdown.sh      # 关机显示脚本
├── systemd/
│   └── qnap-lcd.service     # systemd 服务文件
├── install.sh               # 安装脚本
└── README.md                # 本文件
```

## LCD 串口协议

TS-453A 使用 A125 LCD 控制器，通过串口通信：

- 波特率：1200
- 设备路径：`/dev/ttyS1`（Linux）
- 命令格式：`0x4D` (M) + 命令字节 + 数据

| 命令 | 十六进制 | 说明 |
|------|----------|------|
| 复位 | `M\xFF` | 重置 LCD |
| 清屏 | `M\x0D` | 清除显示内容 |
| 背光开 | `M\x5E\x01` | 打开背光 |
| 背光关 | `M\x5E\x00` | 关闭背光 |
| 写行 | `M\x0C\x行号 内容` | 写入指定行 |

## 故障排除

### LCD 不显示

1. 检查串口设备是否存在：`ls -la /dev/ttyS1`
2. 检查权限：`sudo chmod 666 /dev/ttyS1`
3. 手动测试 LCD：
   ```bash
   stty -F /dev/ttyS1 1200
   printf '\115\136\001' > /dev/ttyS1   # 开背光
   printf '\115\014\000 Hello World!' > /dev/ttyS1  # 写第一行
   ```

### 按钮不响应

1. 确认按钮字符：`cat -vet /dev/ttyS1` 然后按按钮
2. TS-453A 按钮应发送 `A`（UP）和 `B`（DOWN）
3. 检查命名管道：`ls -la /var/run/lcd.pipe`

### ksh 不可用

```bash
# 检查是否安装
which ksh || which mksh

# 如果使用 mksh，修改 shebang
sed -i 's|#!/usr/bin/env ksh|#!/usr/bin/env mksh|' /opt/qnap-lcd/*.ksh
```

### 服务无法启动

```bash
# 查看详细日志
sudo journalctl -u qnap-lcd -n 50

# 检查服务配置
sudo systemctl cat qnap-lcd
```

## 致谢

- **Dirk Brenken (dibdot)** - QnapFreeLCD 原始作者
- **Justin Duplessis (jdupl)** - Linux/Debian 适配
- **elvisimprsntr** - TS-453A 测试和 TrueNAS CORE 适配
- **Stephen Houser (stephenhouser)** - Python LCD 菜单参考实现

## 许可证

GPL-3.0 License - 详见 [LICENSE](LICENSE) 文件