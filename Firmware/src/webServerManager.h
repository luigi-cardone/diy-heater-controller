#ifndef WEB_SERVER_MANAGER_H
#define WEB_SERVER_MANAGER_H

#include <WebServer.h>
#include <functional>


class WifiConnection;
class LogicManager;


class WebServerManager
{

public:

    WebServerManager(
        WifiConnection* wifi,
        LogicManager* logic
    );


    void begin();
    void handleClient();

    void setSecurityToken(
        const String& token
    );


private:

    WebServer server;


    WifiConnection* wifi;
    LogicManager* logic;


    String apiToken = "";


    void configureRoutes();


    bool authenticateRequest();


    void handleGetStatus();
    void handleSetSecurityCode();
    void handleGetSchedule();
    void handleSetSchedule();
    void handleTurnOn();
    void handleTurnOff();


    void sendSuccess(
        const String& json
    );


    void sendError(
        int code,
        const String& message
    );

};


#endif