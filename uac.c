#include "uac.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/usb/IOUSBLib.h>
#include <IOKit/IOCFPlugIn.h>

#define VID 0x0d8c
#define PID 0x0012
#define FU  13

static IOUSBDeviceInterface **dev = NULL;
static void (*user_cb)(void) = NULL;

static CFMutableDictionaryRef match(void) {
    CFMutableDictionaryRef m = IOServiceMatching("IOUSBHostDevice");
    SInt32 v = VID, p = PID;
    CFNumberRef nv = CFNumberCreate(NULL, kCFNumberSInt32Type, &v), np = CFNumberCreate(NULL, kCFNumberSInt32Type, &p);
    CFDictionarySetValue(m, CFSTR("idVendor"), nv);
    CFDictionarySetValue(m, CFSTR("idProduct"), np);
    CFRelease(nv); CFRelease(np);
    return m;
}

static void drop(void) { if (dev) { (*dev)->Release(dev); dev = NULL; } }

static bool ensure(void) {
    if (dev) return true;
    io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, match());
    if (!s) return false;
    IOCFPlugInInterface **pi = NULL; SInt32 score;
    kern_return_t kr = IOCreatePlugInInterfaceForService(s, kIOUSBDeviceUserClientTypeID, kIOCFPlugInInterfaceID, &pi, &score);
    IOObjectRelease(s);
    if (kr || !pi) return false;
    (*pi)->QueryInterface(pi, CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID), (LPVOID *)&dev);
    IODestroyPlugInInterface(pi);
    return dev != NULL;
}

static IOReturn req(UInt8 type, UInt8 r, UInt16 val, void *buf, UInt16 len) {
    for (int attempt = 0; attempt < 2; attempt++) {
        if (!ensure()) return kIOReturnNoDevice;
        IOUSBDevRequest q = { type, r, val, FU << 8, len, buf, 0 };
        IOReturn e = (*dev)->DeviceRequest(dev, &q);
        if (e == kIOReturnSuccess) return e;
        drop();   // puede ser una referencia vieja tras reconectar: reintenta una vez
    }
    return kIOReturnError;
}

bool uac_get(int *mute, double *db) {
    UInt8 m = 0, v[2] = {0};
    if (req(0xA1, 0x81, 0x0100, &m, 1)) return false;   // GET_CUR mute
    if (req(0xA1, 0x81, 0x0200, v, 2)) return false;    // GET_CUR volume
    *mute = m;
    *db = (SInt16)(v[0] | v[1] << 8) / 256.0;
    return true;
}

bool uac_set_mute(int mute) {
    UInt8 m = mute ? 1 : 0;
    return req(0x21, 0x01, 0x0100, &m, 1) == kIOReturnSuccess;   // SET_CUR mute
}

bool uac_set_db(double db) {
    if (db < -23) db = -23;
    if (db > 8) db = 8;
    SInt16 raw = (SInt16)(db * 256);
    UInt8 v[2] = { raw & 0xff, (raw >> 8) & 0xff };
    return req(0x21, 0x01, 0x0200, v, 2) == kIOReturnSuccess;    // SET_CUR volume
}

static void changed(void *ref, io_iterator_t it) {
    io_object_t o;
    while ((o = IOIteratorNext(it))) IOObjectRelease(o);
    drop();
    if (user_cb) user_cb();
}

void uac_watch(void (*cb)(void)) {
    user_cb = cb;
    IONotificationPortRef port = IONotificationPortCreate(kIOMainPortDefault);
    CFRunLoopAddSource(CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(port), kCFRunLoopDefaultMode);
    io_iterator_t a, t;
    IOServiceAddMatchingNotification(port, kIOFirstMatchNotification, match(), changed, NULL, &a);
    IOServiceAddMatchingNotification(port, kIOTerminatedNotification, match(), changed, NULL, &t);
    io_object_t o;
    while ((o = IOIteratorNext(a))) IOObjectRelease(o);   // arma las notificaciones
    while ((o = IOIteratorNext(t))) IOObjectRelease(o);
}
