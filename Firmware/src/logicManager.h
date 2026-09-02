#ifndef LOGIC_MANAGER_H
#define LOGIC_MANAGER_H

#include <Arduino.h>
#include "schedule.h"
#include "storage.h"


class LogicManager
{

public:

    // `storage` is optional - pass nullptr if you don't want schedule
    // persistence (e.g. in a test build).
    LogicManager(Storage* storage = nullptr);


    void begin();

    // HTTP API methods
    String getStatusJson();
    String getScheduleJson();

    bool setSchedule(String json);
    bool setSecurityCode(String json, String& code);
    void turnOn();   // manual call from the app
    void turnOff();  // manual call from the app


    // Internal logic, call every loop()
    void update();


private:

    bool heaterOn;

    String nextEvent;
    String nextAction;

    Schedule schedule;
    Storage* storage;

    // --- Local clock, synced periodically over HTTP ---
    int syncedDay;                   // 0=Sunday..6=Saturday, at last sync
    int syncedMinutes;               // minutes since midnight, at last sync
    unsigned long syncedAtMillis;    // millis() value when the sync happened
    unsigned long lastSyncAttempt;   // millis() of last sync attempt
    bool timeSynced;

    // --- Manual override ---
    // Set by turnOn()/turnOff() (via setManual()) whenever the manual
    // command disagrees with what the schedule currently wants. Cleared
    // automatically inside update() the moment the schedule "catches up"
    // to the manually requested state. Intentionally NOT persisted to
    // storage - it's meant to be transient and is lost on reboot.
    bool manualOverrideActive;
    bool manualDesiredState;

    unsigned long lastCheckMillis;   // rate-limits the schedule check

    static const unsigned long SYNC_INTERVAL_MS = 10UL * 60UL * 1000UL;  // resync every 10 min
    static const unsigned long CHECK_INTERVAL_MS = 1000UL;               // check schedule every 1s

    bool syncTime();
    bool getCurrentTime(int& day, int& minutes);
    long parseUtcOffsetSeconds(const String& offset) const;

    void applyHeaterState(bool on);
    void updateNextEvent();
    void setManual(bool on);

};


#endif