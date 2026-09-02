#ifndef BLUETOOTH_CONNECTION_H
#define BLUETOOTH_CONNECTION_H

#include <Arduino.h>
#include <NimBLEDevice.h>
#include "types.h"

class BluetoothConnection {

private:

    NimBLEServer* server;

    NimBLECharacteristic* configCharacteristic;
    NimBLECharacteristic* statusCharacteristic;

    String ssid;
    String password;
    bool tokenAcknowledged = false;

    void setStatus(String status);


public:

    BluetoothConnection();


    void startConnection();
    void stopConnection();

    bool getWifiCredentials(
        String& outSSID,
        String& outPassword
    );


    void setCredentials(
        String newSSID,
        String newPassword
    );
    void sendSecurityToken(String token);
    void sendMacAddress();

    void clearCredentials();

    void sendState(DeviceState state);
    bool isTokenAcknowledged();

    void clearTokenAcknowledged();

    void setTokenAcknowledged();

};


#endif