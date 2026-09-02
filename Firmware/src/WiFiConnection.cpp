#include "WiFiConnection.h"



WifiConnection::WifiConnection()
{
    connected = false;
}



bool WifiConnection::connect(
    String ssid,
    String password
)
{

    Serial.println(
        "Connecting to WiFi..."
    );


    WiFi.mode(
        WIFI_STA
    );


    WiFi.begin(
        ssid.c_str(),
        password.c_str()
    );



    int timeout = 20;


    while(
        WiFi.status() != WL_CONNECTED &&
        timeout > 0
    )
    {

        delay(500);

        Serial.print(".");

        timeout--;

    }



    if(
        WiFi.status() == WL_CONNECTED
    )
    {

        connected = true;


        Serial.println();

        Serial.println(
            "WiFi connected"
        );


        Serial.println(
            WiFi.localIP()
        );


        return true;
    }



    Serial.println();

    Serial.println(
        "WiFi failed"
    );
    Serial.print("WiFi status: ");
    Serial.println(WiFi.status());


    connected = false;


    return false;
}



bool WifiConnection::isConnected()
{
    return connected;
}



String WifiConnection::getIP()
{

    if(!connected)
        return "";


    return WiFi.localIP().toString();
}

