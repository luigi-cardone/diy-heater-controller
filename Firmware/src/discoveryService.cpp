#include "discoveryService.h"
#include <WiFi.h>

const char* DiscoveryService::DISCOVERY_REQUEST = "DISCOVER_HEATER";


DiscoveryService::DiscoveryService()
{
    port = 4210;
    started = false;
}


void DiscoveryService::begin(uint16_t p)
{
    port = p;
    started = udp.begin(port);

    if(started)
        Serial.println("UDP discovery listening on port " + String(port));
    else
        Serial.println("UDP discovery failed to start");
}


void DiscoveryService::update()
{
    if(!started)
        return;

    int packetSize = udp.parsePacket();
    if(packetSize <= 0)
        return;

    char buf[MAX_PACKET_SIZE];
    int len = udp.read(buf, MAX_PACKET_SIZE - 1);

    if(len <= 0)
        return;

    buf[len] = '\0';

    // Ignore anything that isn't our exact discovery magic string - this
    // is a shared broadcast channel, other traffic may land here too.
    if(strcmp(buf, DISCOVERY_REQUEST) != 0)
        return;

    String mac = WiFi.macAddress();
    String ip = WiFi.localIP().toString();

    String response = "{\"mac\":\"" + mac + "\",\"ip\":\"" + ip + "\"}";

    // Reply directly (unicast) to whoever sent the broadcast, not another
    // broadcast - no need for the whole network to see the answer.
    udp.beginPacket(udp.remoteIP(), udp.remotePort());
    udp.write((const uint8_t*)response.c_str(), response.length());
    udp.endPacket();

    Serial.println("Discovery request answered: " + response);
}