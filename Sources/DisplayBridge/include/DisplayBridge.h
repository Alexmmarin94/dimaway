#pragma once
#include <stdint.h>
#include <stdbool.h>

// Called only in the short-lived hardware subprocess.
bool DAReadNative(uint32_t display, float *value);
bool DAWriteNative(uint32_t display, float value);
typedef struct DABus DABus;
DABus *DAOpenBus(uint32_t display, bool alternate);
void DACloseBus(DABus *bus);
bool DASendLuminance(DABus *bus, const uint8_t *packet, uint32_t length);
bool DAReadReply(DABus *bus, uint32_t offset, uint8_t *reply, uint32_t length);
