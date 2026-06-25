# 驱动状态和后续代码改动

## 已经完成的板级定义

`hwdef.dat` 已经定义：

- STM32H743VIT6
- 16 MHz HSE
- SWD/ST-Link only, no USB OTG
- UART5 到树莓派 CM5
- UART7 到 JY931
- I2C1
- 8 路 PWM

这部分属于板级定义，不需要改 ArduPilot 飞控算法。

## PAC1934

PAC1934T-I/JQ 的 ADDRSEL 接 GND，所以 7-bit I2C 地址是：

```text
0x10
```

但要让 ArduPilot 把 PAC1934 当电池电流计，还需要电池监测后端驱动，例如：

```text
libraries/AP_BattMonitor/AP_BattMonitor_PAC1934.cpp
libraries/AP_BattMonitor/AP_BattMonitor_PAC1934.h
```

还需要你提供：

```text
每一路 shunt resistor 阻值，例如 0.5 mOhm / 1 mOhm / 2 mOhm
PAC1934 四路分别测什么：总电池、电机、电源模块、树莓派电源等
电压采样接法
是否只用一路，还是四路都用
```

没有分流电阻阻值，电流不能正确换算。

## 温湿度传感器 0x45

`0x45` 常见于 SHT3x 类温湿度传感器，但必须确认具体型号。

ArduPilot 飞控本身通常不依赖环境湿度。可以先把它当 I2C1 外设保留，后续通过 Lua 或自定义驱动上报温度/湿度。

## JY931

JY931 通过 UART7 接入。板级定义已经完成：

```text
SERIAL1 = UART7
```

但 JY931 是否能作为 ArduPilot 主 IMU，取决于 ArduPilot 是否有对应 ExternalAHRS/INS 驱动。

如果没有现成驱动，需要新增类似：

```text
libraries/AP_ExternalAHRS/AP_ExternalAHRS_JY931.cpp
libraries/AP_ExternalAHRS/AP_ExternalAHRS_JY931.h
```

核心工作：

```text
1. 从 SERIAL1_PROTOCOL=36 找到 UART7
2. 读取 JY931 帧
3. 校验帧头和校验和
4. 解析 gyro、accel、angle 或 quaternion
5. 转换坐标系
6. 喂给 ArduPilot ExternalAHRS/INS
7. 实现 healthy 和 pre-arm check
```

如果 JY931 只输出姿态角，没有高频原始 gyro/accel，不建议直接作为主飞控 IMU。
