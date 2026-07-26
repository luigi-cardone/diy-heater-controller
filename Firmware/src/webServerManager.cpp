#include "webServerManager.h"
#include "WifiConnection.h"
#include "logicManager.h"

#include <functional>


WebServerManager::WebServerManager(
    WifiConnection* wifi,
    LogicManager* logic
)
    : server(80),
      wifi(wifi),
      logic(logic)
{
}


void WebServerManager::begin()
{

    const char* headerKeys[] =
    {
        "Authorization"
    };


    server.collectHeaders(
        headerKeys,
        1
    );


    configureRoutes();


    server.begin();


    Serial.println(
        "HTTP server started"
    );

}



void WebServerManager::handleClient()
{
    server.handleClient();
}

void WebServerManager::setSecurityToken(
    const String& token
)
{
    apiToken = token;

    Serial.println(
        "Security token configured"
    );
}

void WebServerManager::configureRoutes()
{

    server.on(
        "/status",
        HTTP_GET,
        std::bind(
            &WebServerManager::handleGetStatus,
            this
        )
    );


    server.on(
        "/schedule",
        HTTP_GET,
        std::bind(
            &WebServerManager::handleGetSchedule,
            this
        )
    );


    server.on(
        "/schedule",
        HTTP_POST,
        std::bind(
            &WebServerManager::handleSetSchedule,
            this
        )
    );


    server.on(
        "/heater/on",
        HTTP_GET,
        std::bind(
            &WebServerManager::handleTurnOn,
            this
        )
    );


    server.on(
        "/heater/off",
        HTTP_GET,
        std::bind(
            &WebServerManager::handleTurnOff,
            this
        )
    );

    server.on(
        "/setSecurityCode",
        HTTP_POST,
        std::bind(
            &WebServerManager::handleSetSecurityCode,
            this
        )
    );

}

bool WebServerManager::authenticateRequest()
{

    if(!server.hasHeader("Authorization"))
    {
        sendError(
            401,
            "Missing authorization"
        );

        return false;
    }


    String header =
        server.header("Authorization");

    String expected =
        "Bearer " + apiToken;


    if(header != expected)
    {
        sendError(
            401,
            "Invalid token"
        );

        return false;
    }


    return true;
}

void WebServerManager::handleGetStatus()
{

    if(!authenticateRequest())
        return;


    String json =
        logic->getStatusJson();


    sendSuccess(json);

}

void WebServerManager::handleSetSecurityCode()
{
    if(!authenticateRequest())
        return;
    String body =
        server.arg("plain");
    String newCode;
    if(logic->setSecurityCode(body, newCode))
    {
        setSecurityToken(newCode);
        sendSuccess(
            "{\"success\":true}"
        );
    }
    else
    {
        sendError(
            400,
            "Invalid Security Token"
        );
    }
}

void WebServerManager::handleGetSchedule()
{

    if(!authenticateRequest())
        return;


    sendSuccess(
        logic->getScheduleJson()
    );

}



void WebServerManager::handleSetSchedule()
{

    if(!authenticateRequest())
        return;


    String body =
        server.arg("plain");


    if(logic->setSchedule(body))
    {
        sendSuccess(
            "{\"success\":true}"
        );
    }
    else
    {
        sendError(
            400,
            "Invalid schedule"
        );
    }

}



void WebServerManager::handleTurnOn()
{

    if(!authenticateRequest())
        return;


    logic->turnOn();


    sendSuccess(
        "{\"success\":true}"
    );

}



void WebServerManager::handleTurnOff()
{

    if(!authenticateRequest())
        return;


    logic->turnOff();


    sendSuccess(
        "{\"success\":true}"
    );

}



void WebServerManager::sendSuccess(
    const String& json
)
{

    server.send(
        200,
        "application/json",
        json
    );

}



void WebServerManager::sendError(
    int code,
    const String& message
)
{

    String json =
        "{\"success\":false,\"error\":\""
        + message +
        "\"}";


    server.send(
        code,
        "application/json",
        json
    );

}