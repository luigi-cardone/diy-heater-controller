#ifndef DISCOVERY_SERVICE_H
#define DISCOVERY_SERVICE_H

#include <Arduino.h>
#include <WiFiUdp.h>

/// Answers plain UDP broadcast discovery requests on the local network.
///
/// This exists as an alternative to mDNS: instead of relying on the
/// client OS's multicast/mDNS resolver (unreliable on Android, especially
/// over phone hotspots), the app broadcasts a short magic string and this
/// class replies directly, unicast, with the device's MAC and current IP.
/// The MAC lets the app confirm it found the expected device rather than
/// just any device that happened to answer.
class DiscoveryService
{

public:

    DiscoveryService();

    // Starts listening on `port`. Safe to call once, after WiFi has
    // connected (needs a valid local IP to bind).
    void begin(uint16_t port = 4210);

    // Call every loop(). Non-blocking - returns immediately if no packet
    // is waiting.
    void update();

private:

    WiFiUDP udp;
    uint16_t port;
    bool started;

    static const char* DISCOVERY_REQUEST;
    static const size_t MAX_PACKET_SIZE = 128;

};

#endif