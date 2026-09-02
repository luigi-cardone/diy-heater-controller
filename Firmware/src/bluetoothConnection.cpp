#include "bluetoothConnection.h"
#include "WiFi.h"

#define SERVICE_UUID \
"aa5cf4ff-5be5-4527-9b5a-b524b10df1a8"

#define CONFIG_UUID \
"a1043a80-4c0b-4b92-a9ac-dbd249a00d40"

#define STATUS_UUID \
"f33d62f3-a657-41b4-acd1-31e1e1496b74"

class ConnectionCallbacks : public NimBLECharacteristicCallbacks {

private:

    BluetoothConnection* parent;


public:

    ConnectionCallbacks(
        BluetoothConnection* p
    )
    {
        parent = p;
    }


    void onWrite(
    NimBLECharacteristic* characteristic,
    NimBLEConnInfo& connInfo
    ) override
    {

        std::string value =
            characteristic->getValue();


        if(value.length() == 0)
            return;


        String data =
            String(value.c_str());

        data.trim();


        // ACK from the mobile app
        if(data == "ACK")
        {
            parent->setTokenAcknowledged();
            Serial.println(
                "Token acknowledged"
            );
            Serial.println(
                "Sending MAC address"
            );

            parent->sendMacAddress();

            return;
        }


        // WiFi credentials
        int separator =
            data.indexOf(';');


        if(separator > 0)
        {

            parent->setCredentials(
                data.substring(0, separator),
                data.substring(separator + 1)
            );

        }

    }
};

void BluetoothConnection::sendMacAddress()
{
    if(statusCharacteristic == nullptr)
        return;

    String mac = WiFi.macAddress();

    String message = "MAC:" + mac;

    statusCharacteristic->setValue(
        message.c_str()
    );

    statusCharacteristic->notify();

    Serial.println(
        "MAC address sent via BLE: " + mac
    );
}


void BluetoothConnection::setTokenAcknowledged()
{
    tokenAcknowledged = true;
}
bool BluetoothConnection::isTokenAcknowledged()
{
    return tokenAcknowledged;
}
void BluetoothConnection::clearTokenAcknowledged()
{
    tokenAcknowledged = false;
}

class ServerCallbacks : public NimBLEServerCallbacks {

    void onConnect(
        NimBLEServer* server,
        NimBLEConnInfo& connInfo
    ) override
    {
        Serial.println(
            "BLE connected"
        );
    }


    void onDisconnect(
        NimBLEServer* server,
        NimBLEConnInfo& connInfo,
        int reason
    ) override
    {
        Serial.println(
            "BLE disconnected"
        );

        NimBLEDevice::startAdvertising();
    }

};




BluetoothConnection::BluetoothConnection()
{
    server = nullptr;

    configCharacteristic = nullptr;
    statusCharacteristic = nullptr;
}



void BluetoothConnection::startConnection()
{

    NimBLEDevice::init(
        "ESP32_Controller"
    );
    tokenAcknowledged = false;

    server =
        NimBLEDevice::createServer();


    server->setCallbacks(
        new ServerCallbacks()
    );



    NimBLEService* service =
        server->createService(
            SERVICE_UUID
        );



    configCharacteristic =
        service->createCharacteristic(
            CONFIG_UUID,
            NIMBLE_PROPERTY::WRITE
        );


    configCharacteristic->setCallbacks(
        new ConnectionCallbacks(this)
    );



    statusCharacteristic =
        service->createCharacteristic(
            STATUS_UUID,
            NIMBLE_PROPERTY::READ |
            NIMBLE_PROPERTY::NOTIFY
        );


    statusCharacteristic->setValue(
        "WAITING_CREDENTIALS"
    );



    server->start();



    NimBLEAdvertising* advertising =
        NimBLEDevice::getAdvertising();


    advertising->addServiceUUID(
        SERVICE_UUID
    );


    advertising->start();



    Serial.println(
        "BLE configuration active"
    );
}
void BluetoothConnection::stopConnection()
{

    NimBLEDevice::stopAdvertising();


    if(server != nullptr)
    {
        server->disconnect(
            server->getPeerInfo(0).getConnHandle()
        );
    }


    NimBLEDevice::deinit(true);


    server = nullptr;
    configCharacteristic = nullptr;
    statusCharacteristic = nullptr;


    Serial.println(
        "BLE configuration stopped"
    );

}
void BluetoothConnection::sendSecurityToken(
    String token
)
{

    if(statusCharacteristic == nullptr)
        return;


    String message =
        "TOKEN:" + token;


    statusCharacteristic->setValue(
        message.c_str()
    );


    statusCharacteristic->notify();


    Serial.println(
        "Security token sent via BLE"
    );

}


void BluetoothConnection::setCredentials(
    String newSSID,
    String newPassword
)
{

    ssid = newSSID;
    password = newPassword;
    ssid.trim();
    password.trim();

    Serial.println("Credentials received");
}



bool BluetoothConnection::getWifiCredentials(
    String& outSSID,
    String& outPassword
)
{

    if(ssid.length() == 0 ||
       password.length() == 0)
        return false;


    outSSID = ssid;
    outPassword = password;


    return true;
}



void BluetoothConnection::clearCredentials()
{
    ssid = "";
    password = "";
}



void BluetoothConnection::setStatus(
    String status
)
{

    if(statusCharacteristic == nullptr)
        return;


    statusCharacteristic->setValue(
        status.c_str()
    );


    statusCharacteristic->notify();

}