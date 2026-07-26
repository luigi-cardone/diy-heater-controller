#include "Schedule.h"


Schedule::Schedule()
{
    for (int d = 0; d < 7; d++)
        intervalCount[d] = 0;
}


int Schedule::dayIndex(const String& day)
{
    static const char* names[7] =
        { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" };

    for (int i = 0; i < 7; i++)
    {
        if (day.equalsIgnoreCase(names[i]))
            return i;
    }

    return -1;
}


const char* Schedule::dayName(int index)
{
    static const char* names[7] =
        { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" };

    if (index < 0 || index > 6)
        return "";

    return names[index];
}


uint16_t Schedule::convertTime(const String& time) const
{
    int sep = time.indexOf(':');

    if (sep == -1)
        return 0;

    int hours = time.substring(0, sep).toInt();
    int minutes = time.substring(sep + 1).toInt();

    return (uint16_t)(hours * 60 + minutes);
}


String Schedule::formatTime(uint16_t minutes) const
{
    char buf[6];
    snprintf(buf, sizeof(buf), "%02d:%02d", minutes / 60, minutes % 60);
    return String(buf);
}


bool Schedule::loadFromJson(const String& json)
{
    DynamicJsonDocument doc(4096);
    DeserializationError err = deserializeJson(doc, json);

    if (err)
        return false;

    // Build into temporaries first so a partially-bad payload never leaves
    // us with a mix of old and new data.
    uint8_t newIntervalCount[7] = { 0, 0, 0, 0, 0, 0, 0 };
    TimeInterval newIntervals[7][MAX_INTERVALS_PER_DAY];

    for (JsonPair kv : doc.as<JsonObject>())
    {
        int d = dayIndex(kv.key().c_str());

        if (d == -1)
            continue;

        JsonArray arr = kv.value().as<JsonArray>();
        uint8_t count = 0;

        for (JsonObject item : arr)
        {
            if (count >= MAX_INTERVALS_PER_DAY)
                break;

            if (!item.containsKey("start") || !item.containsKey("end"))
                continue;

            TimeInterval interval;
            interval.startMinutes = convertTime(item["start"].as<String>());
            interval.endMinutes = convertTime(item["end"].as<String>());
            interval.active = item.containsKey("active") ? item["active"].as<bool>() : true;

            newIntervals[d][count] = interval;
            count++;
        }

        newIntervalCount[d] = count;
    }

    for (int d = 0; d < 7; d++)
    {
        intervalCount[d] = newIntervalCount[d];

        for (int i = 0; i < newIntervalCount[d]; i++)
            intervals[d][i] = newIntervals[d][i];
    }

    return true;
}


String Schedule::toJson() const
{
    DynamicJsonDocument doc(4096);

    for (int d = 0; d < 7; d++)
    {
        if (intervalCount[d] == 0)
            continue;

        JsonArray arr = doc.createNestedArray(dayName(d));

        for (int i = 0; i < intervalCount[d]; i++)
        {
            JsonObject obj = arr.createNestedObject();
            obj["start"] = formatTime(intervals[d][i].startMinutes);
            obj["end"] = formatTime(intervals[d][i].endMinutes);
            obj["active"] = intervals[d][i].active;
        }
    }

    String out;
    serializeJson(doc, out);
    return out;
}


int Schedule::findInterval(int day, int minutes) const
{
    if (day < 0 || day > 6)
        return -1;

    for (int i = 0; i < intervalCount[day]; i++)
    {
        const TimeInterval& iv = intervals[day][i];

        if (minutes >= iv.startMinutes && minutes < iv.endMinutes)
            return i;
    }

    return -1;
}


bool Schedule::shouldBeOn(int day, int minutes) const
{
    int idx = findInterval(day, minutes);

    if (idx == -1)
        return false;

    return intervals[day][idx].active;
}


bool Schedule::setIntervalActive(int day, int index, bool active)
{
    if (day < 0 || day > 6)
        return false;

    if (index < 0 || index >= intervalCount[day])
        return false;

    intervals[day][index].active = active;
    return true;
}


void Schedule::resetDay(int day)
{
    if (day < 0 || day > 6)
        return;

    for (int i = 0; i < intervalCount[day]; i++)
        intervals[day][i].active = true;
}


void Schedule::resetAll()
{
    for (int d = 0; d < 7; d++)
        resetDay(d);
}


uint8_t Schedule::getIntervalCount(int day) const
{
    if (day < 0 || day > 6)
        return 0;

    return intervalCount[day];
}


TimeInterval Schedule::getInterval(int day, int index) const
{
    if (day < 0 || day > 6 || index < 0 || index >= intervalCount[day])
        return TimeInterval{ 0, 0, false };

    return intervals[day][index];
}