#include "MemoryTrim.h"

#include <QtGlobal>

#ifdef __GLIBC__
#include <malloc.h>
#endif

bool MemoryTrim::trim() const
{
#ifdef __GLIBC__
    return malloc_trim(0) != 0;
#else
    return false;
#endif
}

bool MemoryTrim::tune(int arenaMax, int mmapThreshold, int trimThreshold, int topPad) const
{
#ifdef __GLIBC__
    bool ok = true;
    if (arenaMax > 0)
        ok = mallopt(M_ARENA_MAX, arenaMax) == 1 && ok;
    if (mmapThreshold > 0)
        ok = mallopt(M_MMAP_THRESHOLD, mmapThreshold) == 1 && ok;
    if (trimThreshold >= 0)
        ok = mallopt(M_TRIM_THRESHOLD, trimThreshold) == 1 && ok;
    if (topPad >= 0)
        ok = mallopt(M_TOP_PAD, topPad) == 1 && ok;
    return ok;
#else
    Q_UNUSED(arenaMax)
    Q_UNUSED(mmapThreshold)
    Q_UNUSED(trimThreshold)
    Q_UNUSED(topPad)
    return false;
#endif
}
