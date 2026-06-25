# 我改了什么，以及明天怎么用

这份文件是给你明天回办公室直接看的。  
一句话总结：这个 GitHub 仓库不是已经编译好的固件，而是给 ArduPilot 用的自定义板级配置包。你需要把它复制进 ArduPilot 源码，然后编译出固件。你的板子没有 USB OTG，所以主固件建议用 ST-Link 烧 `.bin`。

## 1. 我改了什么

我创建了一个自定义 ArduPilot 板子目录：

```text
libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934/
```

里面有：

```text
hwdef.dat
hwdef-bl.dat
defaults-bringup.parm
defaults-external-ahrs.parm
```

还加了：

```text
INSTALL.md
README.md
docs/wiring-and-parameters.md
docs/driver-status.md
tools/jy931_uart_monitor.lua
```

这些文件的作用：

| 文件 | 作用 |
| --- | --- |
| `hwdef.dat` | ArduPilot 主固件的板级定义 |
| `hwdef-bl.dat` | bootloader 的板级定义 |
| `defaults-bringup.parm` | 第一次测试用参数 |
| `defaults-external-ahrs.parm` | 以后接入 ExternalAHRS/JY931 驱动时用 |
| `tools/jy931_uart_monitor.lua` | 测 UART7 是否收到 JY931 数据 |
| `INSTALL.md` | 安装和编译步骤 |

## 2. 硬件配置现在是什么

### MCU 和时钟

```text
MCU: STM32H743VIT6
HSE: 16 MHz
```

在 `hwdef.dat` 里写的是：

```text
MCU STM32H7xx STM32H743xx
OSCILLATOR_HZ 16000000
```

### SWD

```text
PA13 -> SWDIO
PA14 -> SWCLK
```

你的板子没有 USB/OTG，所以 `hwdef.dat` 里已经删除了 `OTG1`、`PA11`、`PA12`。

### 串口映射

`hwdef.dat` 里写的是：

```text
SERIAL_ORDER UART5 UART7
```

意思是：

| ArduPilot 参数口 | STM32 外设 | 用途 |
| --- | --- | --- |
| `SERIAL0` | UART5 | 树莓派 CM5 MAVLink2 |
| `SERIAL1` | UART7 | JY931 IMU 串口 |

所以树莓派 MAVLink 用：

```text
SERIAL0_PROTOCOL 2
SERIAL0_BAUD 921
```

JY931 测试阶段用：

```text
SERIAL1_PROTOCOL 28
SERIAL1_BAUD 115
```

`28` 是 scripting，用来给 Lua 脚本读 UART7 原始数据。它不是正式 IMU 驱动。

### UART 引脚

```text
UART5_TX -> PC12
UART5_RX -> PD2

UART7_TX -> PE8
UART7_RX -> PE7
```

连接树莓派：

```text
PC12 UART5_TX -> CM5 UART_RX
PD2  UART5_RX <- CM5 UART_TX
GND            -> GND
```

连接 JY931：

```text
PE8 UART7_TX -> JY931 RX
PE7 UART7_RX <- JY931 TX
GND          -> GND
```

### I2C1

```text
PB8 -> I2C1_SCL
PB9 -> I2C1_SDA
```

I2C1 上设备：

| 设备 | 地址 |
| --- | --- |
| 温湿度传感器 | `0x45` |
| PAC1934T-I/JQ | `0x10` |

PAC1934 的 `ADDRSEL` 接地，所以地址是 `0x10`。

### 8 路 PWM

你给的 PWM 引脚已经写进去了：

| 输出 | STM32 引脚 | 定时器 | ArduPilot 输出 |
| --- | --- | --- | --- |
| CH1 | PA8 | TIM1_CH1 | `PWM(1)` / `SERVO1` |
| CH2 | PE11 | TIM1_CH2 | `PWM(2)` / `SERVO2` |
| CH3 | PE13 | TIM1_CH3 | `PWM(3)` / `SERVO3` |
| CH4 | PE14 | TIM1_CH4 | `PWM(4)` / `SERVO4` |
| CH5 | PD14 | TIM4_CH3 | `PWM(5)` / `SERVO5` |
| CH6 | PD15 | TIM4_CH4 | `PWM(6)` / `SERVO6` |
| CH7 | PA0 | TIM5_CH1 | `PWM(7)` / `SERVO7` |
| CH8 | PA1 | TIM5_CH2 | `PWM(8)` / `SERVO8` |

`hwdef.dat` 里的实际写法：

```text
PA8  TIM1_CH1 TIM1 PWM(1) GPIO(50)
PE11 TIM1_CH2 TIM1 PWM(2) GPIO(51)
PE13 TIM1_CH3 TIM1 PWM(3) GPIO(52)
PE14 TIM1_CH4 TIM1 PWM(4) GPIO(53)
PD14 TIM4_CH3 TIM4 PWM(5) GPIO(54)
PD15 TIM4_CH4 TIM4 PWM(6) GPIO(55)
PA0  TIM5_CH1 TIM5 PWM(7) GPIO(56)
PA1  TIM5_CH2 TIM5 PWM(8) GPIO(57)
```

## 3. 我没有改什么

我没有改 ArduPilot 主源码里的飞控算法。

还没有改这些：

```text
ArduCopter/
libraries/AP_Motors/
libraries/AP_ExternalAHRS/
libraries/AP_BattMonitor/
```

也就是说：

- 还没有生成 `arducopter.bin`
- 还没有写 JY931 正式 C++ 驱动
- 还没有写 PAC1934 正式电池监测驱动

现在完成的是板级 bring-up 配置，可以先测试硬件通不通。

## 4. 明天办公室怎么用

### 第一步：下载 ArduPilot

```bash
cd ~/Documents
git clone --recurse-submodules https://github.com/ArduPilot/ardupilot.git
cd ardupilot
```

如果已经下载过：

```bash
cd ~/Documents/ardupilot
git submodule update --init --recursive
```

### 第二步：安装编译环境

macOS：

```bash
cd ~/Documents/ardupilot
Tools/environment_install/install-prereqs-mac.sh
```

Ubuntu / WSL2：

```bash
cd ~/Documents/ardupilot
Tools/environment_install/install-prereqs-ubuntu.sh -y
. ~/.profile
```

### 第三步：下载这个板级仓库

```bash
cd ~/Documents
git clone git@github.com:adrianlee8/ardupilot-h743vit6-user-board.git
```

如果 SSH 不方便，用 HTTPS：

```bash
git clone https://github.com/adrianlee8/ardupilot-h743vit6-user-board.git
```

### 第四步：复制板级文件进 ArduPilot

```bash
cp -R ~/Documents/ardupilot-h743vit6-user-board/libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934 \
  ~/Documents/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/
```

确认复制成功：

```bash
ls ~/Documents/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934
```

应该看到：

```text
hwdef.dat
hwdef-bl.dat
defaults-bringup.parm
defaults-external-ahrs.parm
```

### 第五步：编译 bootloader

```bash
cd ~/Documents/ardupilot
Tools/scripts/build_bootloaders.py MyH743JY931PAC1934
```

成功后通常会有：

```text
Tools/bootloaders/MyH743JY931PAC1934_bl.bin
```

### 第六步：烧录 bootloader

用 ST-Link 和 STM32CubeProgrammer。

烧录文件：

```text
Tools/bootloaders/MyH743JY931PAC1934_bl.bin
```

烧录地址：

```text
0x08000000
```

烧录后复位板子。

### 第七步：编译 ArduCopter 主固件

```bash
cd ~/Documents/ardupilot
./waf configure --board MyH743JY931PAC1934
./waf copter
```

编译成功后才会生成：

```text
build/MyH743JY931PAC1934/bin/arducopter.bin
```

因为你的板子没有 USB OTG，实际烧录优先使用 `.bin`。如果构建目录里也出现 `.apj`，那是给 bootloader 上传流程用的，不是明天第一阶段的主路径。

### 第八步：烧录主固件

用 ST-Link / STM32CubeProgrammer 烧：

```text
build/MyH743JY931PAC1934/bin/arducopter.bin
```

烧录地址：

```text
0x08020000
```

### 第九步：加载测试参数

第一次测试加载：

```text
defaults-bringup.parm
```

这个文件在：

```text
~/Documents/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934/defaults-bringup.parm
```

它会配置：

```text
SERIAL0/UART5 -> 树莓派 MAVLink2
SERIAL1/UART7 -> JY931 原始串口测试
SERVO1-8 -> DO_SET_SERVO 台架测试
```

## 5. 明天测试顺序

不要装螺旋桨。

按这个顺序测：

```text
1. ST-Link 能连接 STM32H743
2. bootloader 能烧进去
3. arducopter.bin 能用 ST-Link 烧到 0x08020000
4. 树莓派 CM5 能通过 UART5 收到 MAVLink heartbeat
5. UART7 能收到 JY931 数据
6. I2C1 能扫到 0x45 和 0x10
7. 8 路 PWM 用示波器都有波形
```

## 6. 树莓派 MAVLink 测试

树莓派上：

```bash
mavproxy.py --master=/dev/serial0,921600
```

如果不通，先降速：

飞控参数：

```text
SERIAL0_BAUD 115
```

树莓派：

```bash
mavproxy.py --master=/dev/serial0,115200
```

## 7. 8 路 PWM 测试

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

示波器看 8 路是否都是 1500 us。

## 8. 重要提醒

现在这个阶段叫 bring-up。

bring-up 的目标是：

```text
板子能启动
UART 能通
I2C 能扫到设备
PWM 能输出
```

这还不是最终可飞版本。

JY931 和 PAC1934 还需要后续确认驱动：

- JY931 要进入 ArduPilot 姿态解算，需要正式 ExternalAHRS/IMU 驱动。
- PAC1934 要进入电池监测，需要正式 AP_BattMonitor 驱动，还要知道每一路分流电阻阻值。

明天不要上桨，不要直接飞。
