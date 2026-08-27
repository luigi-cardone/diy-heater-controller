#ifndef STORAGE_H
#define STORAGE_H

#include <Arduino.h>
#include <Preferences.h>

class Storage {

private:
    Preferences preferences;      // "wifi" namespace: ssid/password/token
    Preferences schedulePrefs;    // "schedule" namespace: schedule JSON

public:
    Storage();

    bool begin();

    void saveWifiCredentials(
        const String& ssid,
        const String& password
    );

    bool loadWifiCredentials(
        String& ssid,
        String& password
    );

    void saveSecurityToken(
        const String& token
    );

    bool loadSecurityToken(
        String& token
    );

    void clearWifiCredentials();
    void clearAllPreferences();
    void clearAllData();
    void saveSchedule(
        const String& json
    );

    bool loadSchedule(
        String& json
    );

    void clearSchedule();
};

#endif