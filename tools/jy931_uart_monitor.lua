-- JY931 UART monitor for ArduPilot Lua scripting.
--
-- Usage:
-- 1. Set the UART connected to JY931 to SERIALx_PROTOCOL = 28 (Scripting).
--    In this board example, SERIAL2 is UART7.
-- 2. Set SERIAL2_BAUD to the JY931 baud rate, commonly 115.
-- 3. Enable scripting: SCR_ENABLE = 1.
-- 4. Copy this file to the flight controller SD card scripts directory.
--
-- This script is for bench bring-up only. It does not feed JY931 data into
-- ArduPilot's flight-control IMU/EKF pipeline.

local PORT_INDEX = 0
local BAUD = 115200

local port = serial:find_serial(PORT_INDEX)
if not port then
    gcs:send_text(3, "JY931: scripting serial port not found")
    return
end

port:begin(BAUD)
port:set_flow_control(0)

local buf = {}
local last_report_ms = 0
local latest_acc = nil
local latest_gyro = nil
local latest_angle = nil

local function s16(lo, hi)
    local v = lo + hi * 256
    if v >= 32768 then
        v = v - 65536
    end
    return v
end

local function checksum_ok(frame)
    local sum = 0
    for i = 1, 10 do
        sum = (sum + frame[i]) % 256
    end
    return sum == frame[11]
end

local function parse_frame(frame)
    local frame_type = frame[2]

    if frame_type == 0x51 then
        latest_acc = {
            x = s16(frame[3], frame[4]) / 32768.0 * 16.0,
            y = s16(frame[5], frame[6]) / 32768.0 * 16.0,
            z = s16(frame[7], frame[8]) / 32768.0 * 16.0,
        }
    elseif frame_type == 0x52 then
        latest_gyro = {
            x = s16(frame[3], frame[4]) / 32768.0 * 2000.0,
            y = s16(frame[5], frame[6]) / 32768.0 * 2000.0,
            z = s16(frame[7], frame[8]) / 32768.0 * 2000.0,
        }
    elseif frame_type == 0x53 then
        latest_angle = {
            roll = s16(frame[3], frame[4]) / 32768.0 * 180.0,
            pitch = s16(frame[5], frame[6]) / 32768.0 * 180.0,
            yaw = s16(frame[7], frame[8]) / 32768.0 * 180.0,
        }
    end
end

local function consume_buffer()
    while #buf >= 11 do
        if buf[1] ~= 0x55 then
            table.remove(buf, 1)
        else
            local frame = {}
            for i = 1, 11 do
                frame[i] = buf[i]
            end

            if checksum_ok(frame) then
                parse_frame(frame)
                for _ = 1, 11 do
                    table.remove(buf, 1)
                end
            else
                table.remove(buf, 1)
            end
        end
    end
end

local function report()
    if latest_angle then
        gcs:send_text(
            6,
            string.format(
                "JY931 angle R%.1f P%.1f Y%.1f",
                latest_angle.roll,
                latest_angle.pitch,
                latest_angle.yaw
            )
        )
    end

    if latest_acc then
        gcs:send_text(
            6,
            string.format(
                "JY931 acc %.2f %.2f %.2f g",
                latest_acc.x,
                latest_acc.y,
                latest_acc.z
            )
        )
    end

    if latest_gyro then
        gcs:send_text(
            6,
            string.format(
                "JY931 gyro %.1f %.1f %.1f dps",
                latest_gyro.x,
                latest_gyro.y,
                latest_gyro.z
            )
        )
    end
end

function update()
    while port:available() > 0 do
        local b = port:read()
        if b >= 0 then
            buf[#buf + 1] = b
        end

        if #buf > 256 then
            table.remove(buf, 1)
        end
    end

    consume_buffer()

    local now_ms = millis()
    if now_ms - last_report_ms > 1000 then
        last_report_ms = now_ms
        report()
    end

    return update, 20
end

gcs:send_text(6, "JY931 UART monitor started")
return update()

