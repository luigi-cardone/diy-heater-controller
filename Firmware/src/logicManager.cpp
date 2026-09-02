#include "logicManager.h"
#include <HTTPClient.h>
#include <WiFiClientSecure.h>
#include <ArduinoJson.h>

#define RELAY_PIN 16


LogicManager::LogicManager(Storage* storage)
{
    heaterOn = false;

    nextEvent = "";
    nextAction = "";

    this->storage = storage;

    syncedDay = 0;
    syncedMinutes = 0;
    syncedAtMillis = 0;
    lastSyncAttempt = 0;
    timeSynced = false;

    manualOverrideActive = false;
    manualDesiredState = false;

    lastCheckMillis = 0;
}


void LogicManager::begin()
{
    pinMode(RELAY_PIN, OUTPUT);
    digitalWrite(RELAY_PIN, LOW); // start off (assumes HIGH = relay energized/on)

    if (storage != nullptr)
    {
        String json;

        if (storage->loadSchedule(json))
        {
            if (schedule.loadFromJson(json))
                Serial.println("Schedule restored from storage");
            else
                Serial.println("Stored schedule was invalid, ignoring");
        }
        else
        {
            Serial.println("No stored schedule found");
        }
    }

    syncTime();
    updateNextEvent();
}


String LogicManager::getStatusJson()
{
    String json = "{";

    json += "\"heater\":";
    json += heaterOn ? "true" : "false";

    json += ",";

    json += "\"next_event\":\"";
    json += nextEvent;
    json += "\"";

    json += ",";

    json += "\"action\":\"";
    json += nextAction;
    json += "\"";

    json += ",";

    json += "\"time_synced\":";
    json += timeSynced ? "true" : "false";

    json += "}";

    return json;
}


String LogicManager::getScheduleJson()
{
    return "{\"schedule\":" + schedule.toJson() + "}";
}


bool LogicManager::setSchedule(String json)
{
    // Expected shape: {"Monday":[{"start":"08:00","end":"10:00","active":true}], ...}
    if (!schedule.loadFromJson(json))
        return false;

    if (storage != nullptr)
        storage->saveSchedule(json);

    updateNextEvent();

    return true;
}

bool LogicManager::setSecurityCode(String json, String& code)
{
    DynamicJsonDocument doc(256);
    if (deserializeJson(doc, json))
        return false;
    if (!doc.containsKey("code"))
        return false;
    code = doc["code"].as<String>();
    if (code.length() != 6)
        return false;
    if (storage != nullptr)
        storage->saveSecurityToken(code);
    return true;
}



void LogicManager::applyHeaterState(bool on)
{
    heaterOn = on;

    Serial.println(on ? "Heater ON" : "Heater OFF");
    digitalWrite(RELAY_PIN, on ? HIGH : LOW);
}


void LogicManager::turnOn()
{
    setManual(true);
}


void LogicManager::turnOff()
{
    setManual(false);
}


// Records what the app just asked for and figures out whether that
// disagrees with what the schedule currently wants. If it does, the
// override stays "active" so update() keeps honoring the manual command
// instead of immediately flipping the relay back to match the schedule.
// The override clears itself in update() once the schedule catches up -
// no explicit "resume schedule" call is needed.
void LogicManager::setManual(bool on)
{
    manualDesiredState = on;

    int day, minutes;
    bool haveTime = getCurrentTime(day, minutes);

    // If we don't have synced time yet we can't know what the schedule
    // "wants" right now, so force the override on - update() will
    // reconcile it correctly as soon as time syncs.
    bool scheduledState = haveTime ? schedule.shouldBeOn(day, minutes) : !on;

    manualOverrideActive = (on != scheduledState);

    applyHeaterState(on);
    updateNextEvent();
}


bool LogicManager::syncTime()
{
    lastSyncAttempt = millis();

    WiFiClientSecure client;
    client.setInsecure(); // skips cert validation - fine for a public read-only
                           // endpoint; pin time.now's root CA if you want it hardened.

    HTTPClient http;
    http.begin(client, "https://time.now/developer/api/ip");

    int code = http.GET();

    if (code != 200)
    {
        http.end();
        return false;
    }

    String payload = http.getString();
    http.end();

    DynamicJsonDocument doc(1024);
    if (deserializeJson(doc, payload))
        return false;

    if (!doc.containsKey("unixtime") || !doc.containsKey("utc_offset"))
        return false;

    long unixtime = doc["unixtime"];
    long offsetSeconds = parseUtcOffsetSeconds(doc["utc_offset"].as<String>());

    // Shift UTC epoch seconds into this location's local wall-clock time.
    long localEpoch = unixtime + offsetSeconds;

    if (localEpoch < 0)
        return false;

    long localDays = localEpoch / 86400L;
    long secondsOfDay = localEpoch % 86400L;

    // Jan 1 1970 (epoch day 0) was a Thursday -> index 4 in 0=Sunday..6=Saturday.
    int dow = (int)((localDays + 4) % 7);
    if (dow < 0)
        dow += 7;

    syncedDay = dow;
    syncedMinutes = (int)(secondsOfDay / 60);
    syncedAtMillis = millis();
    timeSynced = true;

    return true;
}


long LogicManager::parseUtcOffsetSeconds(const String& offset) const
{
    // Expects "+HH:MM" or "-HH:MM", e.g. "+01:00" or "-05:30".
    if (offset.length() < 6)
        return 0;

    char sign = offset.charAt(0);
    int hh = offset.substring(1, 3).toInt();
    int mm = offset.substring(4, 6).toInt();

    long total = hh * 3600L + mm * 60L;

    return (sign == '-') ? -total : total;
}


bool LogicManager::getCurrentTime(int& day, int& minutes)
{
    if (!timeSynced)
        return false;

    unsigned long elapsedMin = (millis() - syncedAtMillis) / 60000UL;

    unsigned long total = (unsigned long)syncedMinutes + elapsedMin;
    unsigned long dayOffset = total / 1440UL;

    day = (syncedDay + (int)dayOffset) % 7;
    minutes = total % 1440UL;

    return true;
}


void LogicManager::update()
{
    unsigned long now = millis();

    // Resync with the time API periodically, not every tick.
    if (now - lastSyncAttempt >= SYNC_INTERVAL_MS)
        syncTime();

    // Only actually evaluate the schedule about once a second.
    if (now - lastCheckMillis < CHECK_INTERVAL_MS)
        return;

    lastCheckMillis = now;

    int day, minutes;
    if (!getCurrentTime(day, minutes))
        return; // no valid time yet, leave the relay alone

    bool scheduledState = schedule.shouldBeOn(day, minutes);

    if (manualOverrideActive && scheduledState == manualDesiredState)
    {
        // Schedule has caught up to what was manually set - hand control
        // back to the schedule.
        manualOverrideActive = false;
    }

    bool desiredState = manualOverrideActive ? manualDesiredState : scheduledState;

    // Only touch the relay if the desired state actually differs from the
    // current one - never re-trigger it needlessly.
    if (desiredState != heaterOn)
        applyHeaterState(desiredState);

    updateNextEvent();
}


void LogicManager::updateNextEvent()
{
    int day, minutes;
    if (!getCurrentTime(day, minutes))
    {
        nextEvent = "";
        nextAction = "";
        return;
    }

    int bestDistance = -1;
    String bestTime = "";
    String bestAction = "";

    // Scan today first, then up to 6 days ahead, and keep the closest
    // still-active start/end boundary.
    for (int offset = 0; offset < 7; offset++)
    {
        int d = (day + offset) % 7;
        uint8_t count = schedule.getIntervalCount(d);

        for (int i = 0; i < count; i++)
        {
            TimeInterval iv = schedule.getInterval(d, i);

            if (!iv.active)
                continue;

            int candidates[2] = { iv.startMinutes, iv.endMinutes };
            const char* actions[2] = { "ON", "OFF" };

            for (int c = 0; c < 2; c++)
            {
                int distance = offset * 1440 + candidates[c] - minutes;

                if (distance <= 0)
                    continue; // already passed

                if (bestDistance == -1 || distance < bestDistance)
                {
                    bestDistance = distance;

                    char buf[6];
                    snprintf(buf, sizeof(buf), "%02d:%02d", candidates[c] / 60, candidates[c] % 60);
                    bestTime = String(buf);
                    bestAction = actions[c];
                }
            }
        }

        if (offset == 0 && bestDistance != -1)
            break; // something later today beats anything further out
    }

    nextEvent = bestTime;
    nextAction = bestAction;
}