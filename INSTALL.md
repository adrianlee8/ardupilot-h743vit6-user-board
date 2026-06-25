# 安装和使用步骤

这个仓库不是一个可以直接双击安装的软件。它里面主要是给 ArduPilot 用的自定义飞控板级文件。

你的使用流程是：

```text
下载 ArduPilot 源码
-> 把本仓库的 MyH743JY931PAC1934 板级目录复制进去
-> 编译 bootloader
-> 用 ST-Link 烧 bootloader
-> 编译 ArduCopter 主固件
-> 用 ST-Link 烧 arducopter.bin
-> 加载 bring-up 参数
-> 测 UART5、UART7、I2C1、8 路 PWM
```

## 1. 下载 ArduPilot

```bash
cd ~/Documents
git clone --recurse-submodules https://github.com/ArduPilot/ardupilot.git
cd ardupilot
```

如果你已经下载过 ArduPilot：

```bash
cd ~/Documents/ardupilot
git submodule update --init --recursive
```

## 2. 安装编译环境

Ubuntu / WSL2：

```bash
Tools/environment_install/install-prereqs-ubuntu.sh -y
. ~/.profile
```

macOS：

```bash
Tools/environment_install/install-prereqs-mac.sh
```

安装完成后重新打开终端。

## 3. 下载你的板级仓库

```bash
cd ~/Documents
git clone git@github.com:adrianlee8/ardupilot-h743vit6-user-board.git
```

如果没有配置 GitHub SSH，也可以用 HTTPS：

```bash
git clone https://github.com/adrianlee8/ardupilot-h743vit6-user-board.git
```

## 4. 复制板级文件到 ArduPilot

```bash
cp -R ~/Documents/ardupilot-h743vit6-user-board/libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934 \
  ~/Documents/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/
```

确认文件存在：

```bash
ls ~/Documents/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934
```

你应该看到：

```text
hwdef.dat
hwdef-bl.dat
defaults-bringup.parm
defaults-external-ahrs.parm
```

## 5. 编译 bootloader

```bash
cd ~/Documents/ardupilot
Tools/scripts/build_bootloaders.py MyH743JY931PAC1934
```

常见输出文件：

```text
Tools/bootloaders/MyH743JY931PAC1934_bl.bin
```

## 6. 第一次烧录 bootloader

第一次必须用 ST-Link 或 STM32CubeProgrammer。

烧录地址：

```text
0x08000000
```

也就是把：

```text
Tools/bootloaders/MyH743JY931PAC1934_bl.bin
```

烧到 STM32H743VIT6 的 Flash 起始地址。

烧完后复位板子。注意：你的板子没有 USB OTG，所以不要期待电脑枚举 USB bootloader。

## 7. 编译 ArduCopter 主固件

```bash
cd ~/Documents/ardupilot
./waf configure --board MyH743JY931PAC1934
./waf copter
```

成功后主固件在：

```text
build/MyH743JY931PAC1934/bin/arducopter.bin
```

如果构建目录里也生成 `.apj`，先不用管。你的板子没有 USB OTG，明天第一阶段直接用 `.bin` 和 ST-Link。

## 8. 烧录主固件

你的板子没有 USB OTG，所以不要走 Mission Planner/QGroundControl 的 USB 上传流程。  
推荐用 ST-Link / STM32CubeProgrammer 直接烧 `.bin`。

烧录文件：

```text
build/MyH743JY931PAC1934/bin/arducopter.bin
```

烧录地址：

```text
0x08020000
```

原因：`hwdef.dat` 里 `FLASH_RESERVE_START_KB 128`，主固件从 Flash 起始地址后 128KB 开始，也就是 `0x08000000 + 0x20000 = 0x08020000`。

## 9. 加载 bring-up 参数

第一次测试用：

```text
defaults-bringup.parm
```

位置：

```text
~/Documents/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934/defaults-bringup.parm
```

它会设置：

```text
SERIAL0 = UART5 -> 树莓派 CM5 MAVLink2
SERIAL1 = UART7 -> JY931 原始串口测试
SERVO1-8_FUNCTION = 0 -> 方便 DO_SET_SERVO 测 PWM
```

## 10. 当前硬件映射

串口：

```text
SERIAL0 = UART5 -> 树莓派 CM5
SERIAL1 = UART7 -> JY931
```

PWM：

```text
CH1 -> PA8  -> PWM(1)
CH2 -> PE11 -> PWM(2)
CH3 -> PE13 -> PWM(3)
CH4 -> PE14 -> PWM(4)
CH5 -> PD14 -> PWM(5)
CH6 -> PD15 -> PWM(6)
CH7 -> PA0  -> PWM(7)
CH8 -> PA1  -> PWM(8)
```

I2C1：

```text
温湿度传感器: 0x45
PAC1934:       0x10
```

## 11. 测树莓派 MAVLink

飞控参数：

```text
SERIAL0_PROTOCOL 2
SERIAL0_BAUD 921
```

树莓派 CM5：

```bash
mavproxy.py --master=/dev/serial0,921600
```

如果不通，先改 115200：

```text
SERIAL0_BAUD 115
```

树莓派：

```bash
mavproxy.py --master=/dev/serial0,115200
```

## 12. 测 8 路 PWM

不要装螺旋桨。

MAVProxy 里输入：

```text
long DO_SET_SERVO 1 1500 0 0 0 0 0
long DO_SET_SERVO 2 1500 0 0 0 0 0
long DO_SET_SERVO 3 1500 0 0 0 0 0
long DO_SET_SERVO 4 1500 0 0 0 0 0
long DO_SET_SERVO 5 1500 0 0 0 0 0
long DO_SET_SERVO 6 1500 0 0 0 0 0
long DO_SET_SERVO 7 1500 0 0 0 0 0
long DO_SET_SERVO 8 1500 0 0 0 0 0
```

用示波器确认每一路都有 1500 us PWM。

## 13. JY931 注意事项

当前文件已经把 UART7 定义好了，但 JY931 不一定能直接作为 ArduPilot 主 IMU。

第一阶段先用：

```text
tools/jy931_uart_monitor.lua
```

确认 UART7 能收到 JY931 数据。

如果要让 JY931 真正进入 EKF/姿态解算，需要确认 ArduPilot 是否已有 JY931 驱动。如果没有，需要新增 `AP_ExternalAHRS_JY931` 驱动。

## 14. PAC1934 注意事项

PAC1934 地址已经确认：

```text
0x10
```

但要让 ArduPilot 把 PAC1934 当电流计，需要 PAC1934 电池监测驱动和分流电阻参数。
