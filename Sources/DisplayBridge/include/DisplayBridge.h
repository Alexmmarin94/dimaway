#pragma once
#include <stdint.h>
#include <stdbool.h>

// Called only in the short-lived hardware subprocess.
bool DAReadNative(uint32_t display, float *value);
bool DAWriteNative(uint32_t display, float value);
typedef struct DABus DABus;
DABus *DAOpenBus(uint32_t display);
void DACloseBus(DABus *bus);
bool DATransfer(DABus *bus, const uint8_t *packet, uint32_t length, uint8_t *reply, int attempt);
