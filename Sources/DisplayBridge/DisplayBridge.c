// Display transport adapted from waydabber/m1ddc (MIT). See THIRD_PARTY_NOTICES.md.
#include "DisplayBridge.h"
#include <CoreGraphics/CoreGraphics.h>
#include <IOKit/IOKitLib.h>
#include <dlfcn.h>
#include <string.h>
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

bool DATransfer(uint32_t display, const uint8_t *packet, uint32_t length, uint8_t *reply) {
#if defined(__arm64__)
    if (CGDisplayIsBuiltin(display) || !packet || length != (reply ? 4 : 6) ||
        packet[1] != (reply ? 1 : 3) || packet[2] != 0x10) return false;
    typedef IOReturn (*Transfer)(CFTypeRef, uint32_t, uint32_t, void *, uint32_t);
    CFTypeRef (*create)(CFAllocatorRef, io_service_t) =
        dlsym(RTLD_DEFAULT, "IOAVServiceCreateWithService");
    Transfer send = dlsym(RTLD_DEFAULT, "IOAVServiceWriteI2C");
    Transfer receive = dlsym(RTLD_DEFAULT, "IOAVServiceReadI2C");
    if (!create || !send || !receive) return false;
    io_service_t proxy = copyProxy(display);
    if (!proxy) return false;
    uint32_t address = chipAddress(proxy);
    CFTypeRef service = create(NULL, proxy);
    IOObjectRelease(proxy);
    if (!service) return false;
    uint8_t data[6];
    memcpy(data, packet, length);
    usleep(10000);
    bool ok = send(service, address, 0x51, data, length) == kIOReturnSuccess;
    if (reply && ok) {
        usleep(50000);
        ok = receive(service, address, 0x51, reply, 12) == kIOReturnSuccess;
    }
    CFRelease(service);
    return ok;
#else
    return false;
#endif
}
