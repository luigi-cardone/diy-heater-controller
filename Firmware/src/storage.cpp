#include "storage.h"

Storage::Storage() {}

bool Storage::begin()
{
    bool wifiOk = preferences.begin("wifi", false);
    bool scheduleOk = schedulePrefs.begin("schedule", false);

    return wifiOk && scheduleOk;
}

void Storage::saveWifiCredentials(
    const String& ssid,
    const String& password
)
{
    preferences.putString("ssid", ssid);
    preferences.putString("password", password);
}

void Storage::saveSecurityToken(
    const String& token
)
{
    preferences.putString("secretToken", token);
}

bool Storage::loadSecurityToken(
    String& token
)
{
    token = preferences.getString("secretToken", "");
    return !token.isEmpty();
}

bool Storage::loadWifiCredentials(
    String& ssid,
    String& password
)
{
    ssid = preferences.getString("ssid", "");
    password = preferences.getString("password", "");

    return !(ssid.isEmpty() || password.isEmpty());
}

void Storage::clearWifiCredentials()
{
    // Only remove the WiFi keys - preferences.clear() would also wipe
    // the saved security token, which lives in the same "wifi" namespace.
    preferences.remove("ssid");
    preferences.remove("password");
}

void Storage::clearAllPreferences()
{
    preferences.clear();
}

void Storage::clearAllData()
{
    schedulePrefs.clear();
}

void Storage::saveSchedule(
    const String& json
)
{
    schedulePrefs.putString("data", json);
}

bool Storage::loadSchedule(
    String& json
)
{
    json = schedulePrefs.getString("data", "");
    return !json.isEmpty();
}

void Storage::clearSchedule()
{
    schedulePrefs.remove("data");
}