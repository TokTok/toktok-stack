// The part of the Windows SDK's <icu.h> that Lean's runtime uses for time zones.
//
// Zig has neither this header nor an import library for Windows' icu.dll, and
// Wine doesn't have the DLL. We look the functions up when they are called, so
// programs start without it. The calls then fail with U_UNSUPPORTED_ERROR.
//
// The constants are from ICU 78.3 (unicode/ucal.h and unicode/utypes.h).
#pragma once

#include <stdint.h>
#include <windows.h>

typedef char16_t UChar;
typedef double UDate;
typedef int8_t UBool;
typedef void* UCalendar;

enum UErrorCode
{
    U_ZERO_ERROR = 0,
    U_UNSUPPORTED_ERROR = 16,
};

inline bool U_FAILURE(UErrorCode code)
{
    return code > U_ZERO_ERROR;
}

enum UCalendarType
{
    UCAL_DEFAULT = 0,
    UCAL_GREGORIAN = 1,
};

enum UCalendarDateFields
{
    UCAL_ZONE_OFFSET = 15,
    UCAL_DST_OFFSET = 16,
};

enum UCalendarDisplayNameType
{
    UCAL_STANDARD = 0,
    UCAL_SHORT_STANDARD = 1,
    UCAL_DST = 2,
    UCAL_SHORT_DST = 3,
};

enum UTimeZoneTransitionType
{
    UCAL_TZ_TRANSITION_NEXT = 0,
};

namespace icu_dll {

inline FARPROC find(const char* name)
{
    static const HMODULE dll = LoadLibraryExW(L"icu.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
    return dll != nullptr ? GetProcAddress(dll, name) : nullptr;
}

// Call an ICU function that has the type `Fn` and takes `status` last.
template <typename Fn, typename... Args>
auto call(const char* name, UErrorCode* status, Args... args)
{
    using Result = decltype(static_cast<Fn*>(nullptr)(args..., status));
    if (auto* fn = reinterpret_cast<Fn*>(find(name))) {
        return fn(args..., status);
    }
    *status = U_UNSUPPORTED_ERROR;
    return Result();
}

} // namespace icu_dll

#define ICU_CALL(function, ...) icu_dll::call<decltype(function)>(#function, status, __VA_ARGS__)

inline UChar* u_strFromUTF8(UChar* dest, int32_t capacity, int32_t* length, const char* src,
                            int32_t src_length, UErrorCode* status)
{
    return ICU_CALL(u_strFromUTF8, dest, capacity, length, src, src_length);
}

inline char* u_strToUTF8(char* dest, int32_t capacity, int32_t* length, const UChar* src,
                         int32_t src_length, UErrorCode* status)
{
    return ICU_CALL(u_strToUTF8, dest, capacity, length, src, src_length);
}

inline UCalendar* ucal_open(const UChar* zone, int32_t length, const char* locale,
                            UCalendarType type, UErrorCode* status)
{
    return ICU_CALL(ucal_open, zone, length, locale, type);
}

// Only `ucal_open` makes calendars, so we have the DLL if there is one to close.
inline void ucal_close(UCalendar* calendar)
{
    if (auto* fn = reinterpret_cast<decltype(ucal_close)*>(icu_dll::find("ucal_close"))) {
        fn(calendar);
    }
}

inline void ucal_setMillis(UCalendar* calendar, UDate date, UErrorCode* status)
{
    ICU_CALL(ucal_setMillis, calendar, date);
}

inline int32_t ucal_get(const UCalendar* calendar, UCalendarDateFields field, UErrorCode* status)
{
    return ICU_CALL(ucal_get, calendar, field);
}

inline int32_t ucal_getTimeZoneDisplayName(const UCalendar* calendar, UCalendarDisplayNameType type,
                                           const char* locale, UChar* result, int32_t capacity,
                                           UErrorCode* status)
{
    return ICU_CALL(ucal_getTimeZoneDisplayName, calendar, type, locale, result, capacity);
}

inline int32_t ucal_getTimeZoneID(const UCalendar* calendar, UChar* result, int32_t capacity,
                                  UErrorCode* status)
{
    return ICU_CALL(ucal_getTimeZoneID, calendar, result, capacity);
}

inline UBool ucal_getTimeZoneTransitionDate(const UCalendar* calendar, UTimeZoneTransitionType type,
                                            UDate* transition, UErrorCode* status)
{
    return ICU_CALL(ucal_getTimeZoneTransitionDate, calendar, type, transition);
}

#undef ICU_CALL
