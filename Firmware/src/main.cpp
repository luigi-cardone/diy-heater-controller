#include "bluetoothConnection.h"
#include "WifiConnection.h"
#include "webServerManager.h"
#include "logicManager.h"
#include "storage.h"
#include "types.h"
#include "securityUtils.h"
#include <ESPmDNS.h>


BluetoothConnection bluetooth;
WifiConnection wifi;
Storage storage;
LogicManager logic(&storage);


WebServerManager webServer(
    &wifi,
    &logic
);



DeviceState state =
    DeviceState::WAITING_CREDENTIALS;


String ssid;
String password;
unsigned long ackStartTime = 0;


void startMDNS()
{
    if(MDNS.begin("heater-controller"))
    {
        Serial.println(
            "mDNS started"
        );

        Serial.println(
            "Device available at http://heater-controller.local"
        );
    }
    else
    {
        Serial.println(
            "mDNS failed"
        );
    }
}


void setup()
{
    Serial.begin(115200);

    storage.begin();

    WiFi.onEvent([](WiFiEvent_t event, WiFiEventInfo_t info) {

        if(event == ARDUINO_EVENT_WIFI_STA_DISCONNECTED)
        {
            Serial.printf(
                "Disconnect reason: %d\n",
                info.wifi_sta_disconnected.reason
            );
        }

    });



    if(storage.loadWifiCredentials(ssid, password))
    {

        if(wifi.connect(ssid, password))
        {

            Serial.println(
                "Connected with stored credentials"
            );


            String token;
            storage.loadSecurityToken(token);
            webServer.setSecurityToken(token);

            startMDNS();

            webServer.begin();
            logic.begin();


            state = DeviceState::IDLE;

        }
        else
        {

            Serial.println(
                "Stored credentials not valid, insert new"
            );

            storage.clearWifiCredentials();
            bluetooth.startConnection();

        }

    }
    else
    {

        Serial.println("No stored credentials found");
        bluetooth.startConnection();

    }

}



void loop()
{

    switch(state)
    {

        case DeviceState::WAITING_CREDENTIALS:
        {

            if(
                bluetooth.getWifiCredentials(
                    ssid,
                    password
                )
            )
            {

                state =
                    DeviceState::CONNECTING_WIFI;
            }

            break;

        }



        case DeviceState::CONNECTING_WIFI:
        {

            Serial.println("Trying WiFi...");
            if(
                wifi.connect(
                    ssid,
                    password
                )
            )
            {

                Serial.println(
                    "Device ready"
                );

                startMDNS();


                storage.saveWifiCredentials(
                    ssid,
                    password
                );

                String token = generatePIN();
                bluetooth.sendSecurityToken(token);
                webServer.setSecurityToken(token);
                storage.saveSecurityToken(token);
                webServer.begin();
                logic.begin();
                ackStartTime = millis();

                state = DeviceState::WAITING_ACK;

            }
            else
            {

                Serial.println("Invalid WiFi credentials");


                bluetooth.clearCredentials();


                state =
                    DeviceState::WAITING_CREDENTIALS;

            }
            break;

        }



        case DeviceState::IDLE:
        {
            webServer.handleClient();
            logic.update();


            break;

        }

        case DeviceState::WAITING_ACK:
        {

            if(bluetooth.isTokenAcknowledged())
            {

                Serial.println(
                    "Token acknowledged"
                );

                bluetooth.clearCredentials();
                bluetooth.stopConnection();


                state = DeviceState::IDLE;

            }
            else if(millis() - ackStartTime > 10000)
            {
                Serial.println("Token ACK timeout");
                bluetooth.clearCredentials();
                state = DeviceState::WAITING_CREDENTIALS;
            }

            break;

        }

    }


    delay(50);

}