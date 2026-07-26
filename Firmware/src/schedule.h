#ifndef SCHEDULE_H
#define SCHEDULE_H

#include <Arduino.h>
#include <ArduinoJson.h>

#define MAX_INTERVALS_PER_DAY 5

struct TimeInterval
{
    uint16_t startMinutes;
    uint16_t endMinutes;
    bool active;
};


class Schedule
{

public:

    Schedule();

    // Expects an object keyed by day name, e.g.:
    // {"Monday":[{"start":"08:00","end":"10:00","active":true}], ...}
    bool loadFromJson(const String& json);

    // Serializes back to the same shape loadFromJson expects.
    String toJson() const;

    bool shouldBeOn(int day, int minutes) const;

    // Index of the interval covering `minutes` on `day`, or -1 if none.
    int findInterval(int day, int minutes) const;

    bool setIntervalActive(int day, int index, bool active);

    // Re-enable every interval for a day (call this on day rollover so
    // yesterday's manual overrides don't linger into next week).
    void resetDay(int day);
    void resetAll();

    uint8_t getIntervalCount(int day) const;
    TimeInterval getInterval(int day, int index) const;


private:

    TimeInterval intervals[7][MAX_INTERVALS_PER_DAY];

    uint8_t intervalCount[7];

    uint16_t convertTime(const String& time) const;
    String formatTime(uint16_t minutes) const;

    static int dayIndex(const String& day);
    static const char* dayName(int index);

};


#endif