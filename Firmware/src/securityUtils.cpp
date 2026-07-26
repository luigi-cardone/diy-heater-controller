#include "securityUtils.h"
#include <esp_system.h>


String generatePIN()
{

    uint32_t randomNumber = esp_random();


    // Generate number between 000000 and 999999
    uint32_t pin =
        randomNumber % 1000000;


    char buffer[7];

    sprintf(
        buffer,
        "%06lu",
        pin
    );


    return String(buffer);
}