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

#define RESET_BUTTON 0
#define HOLD_TIME 5000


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


/// Wipes stored WiFi credentials + token, resets the in-memory BLE-layer
/// state, disconnects from WiFi, and re-starts BLE advertising so the
/// phone app can provision the device again from scratch.
///
/// This is the piece that was missing before: flipping `state` back to
/// WAITING_CREDENTIALS is not enough on its own, because
/// `bluetooth.stopConnection()` was called after the original
/// provisioning succeeded (see the WAITING_ACK case below) — the radio is
/// actually off by the time you're sitting in IDLE, and nothing was
/// calling `bluetooth.startConnection()` again to turn it back on.
void factoryReset()
{
    Serial.println("Factory reset triggered");

    // Stop serving/advertising the now-invalid session before tearing
    // anything else down.
    MDNS.end();

    storage.clearAllPreferences();

    // Clear whatever the BLE layer is holding in RAM — a previously
    // acknowledged token flag from an earlier successful pairing must not
    // leak into the next provisioning attempt (WAITING_ACK checks this
    // flag, and it's otherwise only cleared inside startConnection()).
    bluetooth.clearCredentials();
    bluetooth.clearTokenAcknowledged();

    WiFi.disconnect(true);

    ssid = "";
    password = "";
    ackStartTime = 0;

    bluetooth.startConnection();

    state = DeviceState::WAITING_CREDENTIALS;
}


/// Returns true once per qualifying long-press (button held for
/// HOLD_TIME), and won't fire again until the button has been released
/// and pressed again. Without the latch, holding the button past
/// HOLD_TIME re-triggers the reset every HOLD_TIME for as long as it's
/// held, which would call bluetooth.startConnection() on top of an
/// already-initialized BLE stack.
bool resetButtonLongPressed()
{
    static unsigned long pressedAt = 0;
    static bool armed = true;

    bool pressed = digitalRead(RESET_BUTTON) == LOW;

    if(!pressed)
    {
        pressedAt = 0;
        armed = true;
        return false;
    }

    if(!armed) return false;

    if(pressedAt == 0)
    {
        pressedAt = millis();
        return false;
    }

    if(millis() - pressedAt > HOLD_TIME)
    {
        armed = false; // won't fire again until release
        return true;
    }

    return false;
}


void setup()
{
    Serial.begin(115200);
    pinMode(RESET_BUTTON, INPUT_PULLUP);
    storage.begin();
    Serial.println("Starting Device");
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
        Serial.println("Starting Bluetooth");
        bluetooth.startConnection();

    }

}



void loop()
{
    if(resetButtonLongPressed())
    {
        factoryReset();
    }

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
                Serial.println("Credentials received");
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