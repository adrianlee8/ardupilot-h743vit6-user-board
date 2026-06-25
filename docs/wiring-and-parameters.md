# 接线和参数

## 串口

### UART5 到树莓派 CM5

```text
STM32 UART5_TX PC12 -> CM5 UART_RX
STM32 UART5_RX PD2  <- CM5 UART_TX
GND                 -> GND
```

参数：

```text
SERIAL0_PROTOCOL 2
SERIAL0_BAUD 921
```

树莓派测试：

```bash
mavproxy.py --master=/dev/serial0,921600
```

### UART7 到 JY931

```text
STM32 UART7_TX PE8 -> JY931 RX
STM32 UART7_RX PE7 <- JY931 TX
GND                -> GND
```

bring-up 参数：

```text
SERIAL1_PROTOCOL 28
SERIAL1_BAUD 115
SCR_ENABLE 1
```

如果已经有 JY931 ExternalAHRS 驱动，再改：

```text
SERIAL1_PROTOCOL 36
EAHRS_TYPE <JY931 对应类型>
```

bring-up 阶段可以使用：

```text
tools/jy931_uart_monitor.lua
```

这个脚本读取常见 JY931/JY901 风格的 `0x55` 串口帧，只用于确认 UART7 和数据格式。

## I2C1

```text
PB8 -> I2C1_SCL
PB9 -> I2C1_SDA
```

设备：

```text
温湿度传感器: 0x45
PAC1934:       0x10  # ADDRSEL 接 GND
```

两颗设备可以挂在同一条 I2C1 上，地址不冲突。确认 I2C1 有 3.3 V 上拉电阻。

## PWM

当前示例：

```text
SERVO1 -> PA8  / TIM1_CH1 / PWM(1)
SERVO2 -> PE11 / TIM1_CH2 / PWM(2)
SERVO3 -> PE13 / TIM1_CH3 / PWM(3)
SERVO4 -> PE14 / TIM1_CH4 / PWM(4)
SERVO5 -> PD14 / TIM4_CH3 / PWM(5)
SERVO6 -> PD15 / TIM4_CH4 / PWM(6)
SERVO7 -> PA0  / TIM5_CH1 / PWM(7)
SERVO8 -> PA1  / TIM5_CH2 / PWM(8)
```

MAVProxy 台架测试：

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

不要装螺旋桨测试。
