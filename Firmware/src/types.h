#ifndef DEVICE_STATE_H
#define DEVICE_STATE_H

enum class DeviceState
{
    WAITING_CREDENTIALS,
    CONNECTING_WIFI,
    IDLE,
    WAITING_ACK
};

#endif