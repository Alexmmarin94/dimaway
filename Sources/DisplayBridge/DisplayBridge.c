// Display transport adapted from waydabber/m1ddc (MIT). See THIRD_PARTY_NOTICES.md.
#include "DisplayBridge.h"
#include <CoreGraphics/CoreGraphics.h>
#include <IOKit/IOKitLib.h>
#include <dlfcn.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>

static void *displayServices(void) {
    return dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices",
                  RTLD_LAZY | RTLD_LOCAL);
}

bool DAReadNative(uint32_t display, float *value) {
    if (!CGDisplayIsBuiltin(display) && CGDisplayVendorNumber(display) != 0x610) return false;
    void *lib = displayServices();
    if (!lib) return false;
    int (*get)(uint32_t, float *) = dlsym(lib, "DisplayServicesGetBrightness");
    return get && dlsym(lib, "DisplayServicesSetBrightness") && get(display, value) == 0;
}

bool DAWriteNative(uint32_t display, float value) {
    void *lib = displayServices();
    if (!lib) return false;
    int (*set)(uint32_t, float) = dlsym(lib, "DisplayServicesSetBrightness");
    return set && set(display, value) == 0;
}

#if defined(__arm64__)
static bool propertyEquals(io_service_t node, CFStringRef key, CFStringRef expected) {
    CFTypeRef value = IORegistryEntryCreateCFProperty(node, key, NULL, 0);
    if (!value) return false;
    bool match = CFEqual(value, expected);
    CFRelease(value);
    return match;
}

// Stay inside this display's subtree. Never pick the first external bus on the Mac.
static io_service_t copyProxy(uint32_t display) {
    void *lib = dlopen("/System/Library/Frameworks/CoreDisplay.framework/CoreDisplay", RTLD_LAZY);
    if (!lib) return 0;
    CFDictionaryRef (*copyInfo)(uint32_t) = dlsym(lib, "CoreDisplay_DisplayCreateInfoDictionary");
    CFDictionaryRef info = copyInfo ? copyInfo(display) : NULL;
    if (!info) return 0;
    CFStringRef path = CFDictionaryGetValue(info, CFSTR("IODisplayLocation"));
    io_service_t root = 0;
    if (path && CFGetTypeID(path) == CFStringGetTypeID())
        root = IORegistryEntryCopyFromPath(kIOMainPortDefault, path);
    CFRelease(info);
    if (!root) return 0;

    io_iterator_t iter = 0;
    kern_return_t result = IORegistryEntryCreateIterator(root, kIOServicePlane,
                                                         kIORegistryIterateRecursively, &iter);
    IOObjectRelease(root);
    if (result != KERN_SUCCESS) return 0;
    io_service_t match = 0, node;
    while ((node = IOIteratorNext(iter))) {
        io_name_t name;
        if (IORegistryEntryGetName(node, name) == KERN_SUCCESS &&
            strcmp(name, "DCPAVServiceProxy") == 0 &&
            propertyEquals(node, CFSTR("Location"), CFSTR("External"))) {
            if (match) {
                IOObjectRelease(match);
                IOObjectRelease(node);
                match = 0; // Ambiguous adapter.
                break;
            }
            match = node;
        } else {
            IOObjectRelease(node);
        }
    }
    IOObjectRelease(iter);
    return match;
}

static uint32_t chipAddress(io_service_t proxy) {
    io_service_t parent = 0;
    if (IORegistryEntryGetParentEntry(proxy, kIOServicePlane, &parent) != KERN_SUCCESS)
        return 0x37;
    bool bridge = propertyEquals(parent, CFSTR("EPICProviderClass"), CFSTR("AppleDCPMCDP29XX"));
    IOObjectRelease(parent);
    return bridge ? 0xB7 : 0x37;
}
#endif

typedef IOReturn (*Transfer)(CFTypeRef, uint32_t, uint32_t, void *, uint32_t);
typedef CFTypeRef (*CreateService)(CFAllocatorRef, io_service_t);

struct DABus {
    CFTypeRef service;
    uint32_t address;
    Transfer send;
    Transfer receive;
};

#if defined(__arm64__)
// Some HDMI adapters expose the DDC service outside the framebuffer subtree.
// As a fallback read the EDID over each external service, and accept a match
// only if it is unique on both sides. Never infer identity from port order.
static bool matchesEDID(const uint8_t *data, uint32_t display) {
    const uint8_t header[] = {0, 255, 255, 255, 255, 255, 255, 0};
    if (memcmp(data, header, sizeof(header))) return false;
    uint8_t sum = 0;
    for (int i = 0; i < 128; i++) sum += data[i];
    uint32_t vendor = (data[8] << 8) | data[9];
    uint32_t model = data[10] | (data[11] << 8);
    uint32_t serial = data[12] | (data[13] << 8) | (data[14] << 16) | ((uint32_t)data[15] << 24);
    return sum == 0 && vendor && model && vendor == CGDisplayVendorNumber(display) &&
        model == CGDisplayModelNumber(display) && serial == CGDisplaySerialNumber(display);
}

static io_service_t copyEDIDProxy(uint32_t display, CreateService create, Transfer readI2C) {
    CGDirectDisplayID ids[32];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(32, ids, &count) != kCGErrorSuccess || count >= 32) return 0;
    for (uint32_t i = 0; i < count; i++) {
        if (ids[i] != display && CGDisplayVendorNumber(ids[i]) == CGDisplayVendorNumber(display) &&
            CGDisplayModelNumber(ids[i]) == CGDisplayModelNumber(display) &&
            CGDisplaySerialNumber(ids[i]) == CGDisplaySerialNumber(display)) return 0;
    }

    io_iterator_t iter = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("DCPAVServiceProxy"),
                                     &iter) != KERN_SUCCESS) return 0;
    io_service_t node, match = 0;
    while ((node = IOIteratorNext(iter))) {
        if (propertyEquals(node, CFSTR("Location"), CFSTR("External"))) {
            CFTypeRef handle = create(NULL, node);
            if (handle) {
                uint8_t edid[128] = {0};
                bool valid = readI2C(handle, 0x50, 0, edid, sizeof(edid)) == kIOReturnSuccess &&
                             matchesEDID(edid, display);
                CFRelease(handle);
                if (valid) {
                    if (match) {
                        IOObjectRelease(match);
                        IOObjectRelease(node);
                        match = 0;
                        break;
                    }
                    match = node;
                    continue;
                }
            }
        }
        IOObjectRelease(node);
    }
    IOObjectRelease(iter);
    return match;
}
#endif

DABus *DAOpenBus(uint32_t display, bool alternate) {
#if defined(__arm64__)
    if (CGDisplayIsBuiltin(display)) return NULL;
    CreateService create = dlsym(RTLD_DEFAULT, "IOAVServiceCreateWithService");
    Transfer send = dlsym(RTLD_DEFAULT, "IOAVServiceWriteI2C");
    Transfer receive = dlsym(RTLD_DEFAULT, "IOAVServiceReadI2C");
    if (!create || !send || !receive) return NULL;
    io_service_t proxy = copyProxy(display);
    if (!proxy) proxy = copyEDIDProxy(display, create, receive);
    if (!proxy) return NULL;
    // Only switch between the two known IOAVService DDC transport encodings
    // on this same display service. Never probe arbitrary devices or ports.
    uint32_t address = chipAddress(proxy);
    if (alternate) address = address == 0x37 ? 0xB7 : 0x37;
    CFTypeRef service = create(NULL, proxy);
    IOObjectRelease(proxy);
    if (!service) return NULL;
    DABus *bus = malloc(sizeof(*bus));
    if (bus) *bus = (DABus){service, address, send, receive};
    else CFRelease(service);
    return bus;
#else
    return NULL;
#endif
}

void DACloseBus(DABus *bus) {
    CFRelease(bus->service);
    free(bus);
}

// Permit only Get/Set VCP 0x10. In particular, never request monitor power
// changes, standby, source switching or another display service.
bool DASendLuminance(DABus *bus, const uint8_t *packet, uint32_t length) {
    if (!bus || !packet || (length != 4 && length != 6) ||
        packet[0] != (length == 4 ? 0x82 : 0x84) ||
        packet[1] != (length == 4 ? 1 : 3) || packet[2] != 0x10) return false;
    uint8_t data[6];
    memcpy(data, packet, length);
    usleep(10000);
    return bus->send(bus->service, bus->address, 0x51, data, length) == kIOReturnSuccess;
}

bool DAReadReply(DABus *bus, uint32_t offset, uint8_t *reply, uint32_t length) {
    if (!bus || !reply || (offset != 0 && offset != 0x51) ||
        (length != 11 && length != 12)) return false;
    return bus->receive(bus->service, bus->address, offset, reply, length) == kIOReturnSuccess;
}
