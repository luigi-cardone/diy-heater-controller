#ifndef WIFI_CONNECTION_H
#define WIFI_CONNECTION_H

#include <Arduino.h>
#include <WiFi.h>


class WifiConnection {

private:

    bool connected;


public:

    WifiConnection();


    bool connect(
        String ssid,
        String password
    );


    bool isConnected();


    String getIP();

};


#endif