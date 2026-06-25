# MyH743JY931PAC1934 ArduPilot 板级文件

这是按你当前描述整理的一版自定义 STM32H743VIT6 板级文件：

- MCU：STM32H743VIT6
- HSE：16 MHz
- USB/OTG：没有，只用 ST-Link/SWD
- UART5：接树莓派 CM5，MAVLink2
- UART7：接 JY931 IMU
- I2C1：接温湿度传感器 `0x45`，PAC1934T-I/JQ 电流/功率监测芯片
- PAC1934 ADDRSEL：接 GND，所以 7-bit I2C 地址为 `0x10`
- PWM：8 路，PA8/PE11/PE13/PE14/PD14/PD15/PA0/PA1 对应输出 CH1-CH8

> 需要你确认：PWM 引脚、UART5 引脚、UART7 引脚、I2C1 引脚是否和这里示例一致。如果你的原理图不同，只改 `hwdef.dat` 里对应几行。

## 文件

```text
libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934/
  hwdef.dat
  hwdef-bl.dat
  defaults-bringup.parm
  defaults-external-ahrs.parm
docs/
  wiring-and-parameters.md
  driver-status.md
tools/
  jy931_uart_monitor.lua
```

## 串口映射

`hwdef.dat` 使用：

```text
SERIAL_ORDER UART5 UART7
```

所以参数关系是：

| ArduPilot 参数口 | STM32 外设 | 用途 |
| --- | --- | --- |
| `SERIAL0` | UART5 | 树莓派 CM5 MAVLink2 |
| `SERIAL1` | UART7 | JY931 IMU |

## I2C 地址

| 设备 | 总线 | 7-bit 地址 | 说明 |
| --- | --- | --- | --- |
| 温湿度传感器 | I2C1 | `0x45` | 常见 SHT3x 类地址，但型号仍需确认 |
| PAC1934T-I/JQ | I2C1 | `0x10` | ADDRSEL 接 GND |

## 使用方式

新手建议先看：

```text
WHAT_CHANGED_AND_USAGE.md
INSTALL.md
```

把这个目录里的板级文件复制到 ArduPilot 源码：

```bash
cp -R libraries/AP_HAL_ChibiOS/hwdef/MyH743JY931PAC1934 \
  /path/to/ardupilot/libraries/AP_HAL_ChibiOS/hwdef/
```

编译：

```bash
cd /path/to/ardupilot
./waf configure --board MyH743JY931PAC1934
./waf copter
```

编译 bootloader：

```bash
Tools/scripts/build_bootloaders.py MyH743JY931PAC1934
```

这块板没有 USB OTG。第一次 bring-up 推荐直接用 ST-Link 烧主固件 `.bin`：

```text
build/MyH743JY931PAC1934/bin/arducopter.bin
```

## 重要现实情况

这版是“板级可用版”：SWD、UART5、UART7、I2C1、PWM 都已经定义。

但有两点要分开：

1. JY931 通过 UART7 接入，不等于 ArduPilot 已经能把它当主 IMU。JY931 如果不是 ArduPilot 已支持的 ExternalAHRS，需要新增驱动。
2. PAC1934 地址已确定为 `0x10`，但要让 ArduPilot 把它当电流计/功率计，还需要 PAC1934 的电池监测驱动，并且需要每路分流电阻阻值。

先用 `defaults-bringup.parm` 做硬件连通测试。确认 JY931 协议和 PAC1934 分流电阻后，再做真正飞控集成。

`tools/jy931_uart_monitor.lua` 可以在 bring-up 阶段读取 UART7 上 JY931 的常见 `0x55` 帧，并把角度/加速度/角速度打印到地面站消息。它只用于确认串口和数据帧，不会把 JY931 接入 EKF。
