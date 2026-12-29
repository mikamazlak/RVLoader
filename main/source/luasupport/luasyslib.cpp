#include <gccore.h>
#include <lua.hpp>
#include "luasupport.h"
#include "system.h"

static void pushMemoryCardStatus(lua_State* L, s32 slot) {
    s32 megabits, sectorSize;
    switch (CARD_ProbeEx(slot, &megabits, &sectorSize)) {
        case CARD_ERROR_READY:
            lua_newtable(L);
            luaSetTableIntField(L, "megabits", megabits);
            if (sectorSize > 0) {
                // Two directory copies, two allocation tables and the header are reserved.
                const int blocks = megabits * 131072 / sectorSize;
                if (blocks > 5)
                    luaSetTableIntField(L, "blocks", blocks - 5);
            }
            break;
        case CARD_ERROR_NOCARD:      lua_pushliteral(L, "empty"); break;
        case CARD_ERROR_BUSY:        lua_pushliteral(L, "busy"); break;
        case CARD_ERROR_WRONGDEVICE: lua_pushliteral(L, "other"); break;
        default:                     lua_pushliteral(L, "unavailable"); break;
    }
}

static int lua_Sys_getPeripheralStatus(lua_State* L) {
    if (lua_gettop(L) != 0)
        return luaL_error(L, "wrong number of arguments");

    lua_createtable(L, 0, 5);
    pushMemoryCardStatus(L, CARD_SLOTA);
    lua_setfield(L, -2, "slotA");
    pushMemoryCardStatus(L, CARD_SLOTB);
    lua_setfield(L, -2, "slotB");
    lua_pushstring(L, getUSBPortStatus(0));
    lua_setfield(L, -2, "usb0");
    lua_pushstring(L, getUSBPortStatus(1));
    lua_setfield(L, -2, "usb1");
    lua_pushstring(L, getSDCardStatus());
    lua_setfield(L, -2, "sd");
    return 1;
}

static int lua_Sys_debug(lua_State* L) {
    int argc = lua_gettop(L);
    if (argc != 1) {
        return luaL_error(L, "wrong number of arguments");
    }

    const char* str = luaL_checkstring(L, 1);

    printf(str);

    return 0;
}

static int lua_Sys_bootSysMenu(lua_State* L) {
    int argc = lua_gettop(L);
    if (argc != 0) {
        return luaL_error(L, "wrong number of arguments");
    }

    bootSysMenu();

    return 0;
}

static int lua_Sys_bootPriiloader(lua_State* L) {
    int argc = lua_gettop(L);
    if (argc != 0) {
        return luaL_error(L, "wrong number of arguments");
    }

    bootPriiloader();

    return 0;
}

static int lua_Sys_bootInstaller(lua_State* L) {
    int argc = lua_gettop(L);
    if (argc != 0) {
        return luaL_error(L, "wrong number of arguments");
    }

    bootDOL("/apps/RVLoader/installer.dol", "", false);

    return 0;
}

static int lua_Sys_reboot(lua_State* L) {
    int argc = lua_gettop(L);
    if (argc != 0) {
        return luaL_error(L, "wrong number of arguments");
    }

    reboot();

    return 0;
}

static int lua_Sys_getVersion(lua_State* L) {
    int argc = lua_gettop(L);
    if (argc != 0) {
        return luaL_error(L, "wrong number of arguments");
    }

    lua_pushnumber(L, (float)VER_MAJOR + VER_MINOR / 10.0f);

    return 1;
}

static const luaL_Reg Sys_functions[] = {
    {"getPeripheralStatus", lua_Sys_getPeripheralStatus},
    {"debug", lua_Sys_debug},
    {"bootSysMenu", lua_Sys_bootSysMenu},
    {"bootPriiloader", lua_Sys_bootPriiloader},
    {"bootInstaller", lua_Sys_bootInstaller},
    {"reboot", lua_Sys_reboot},
    {"getVersion", lua_Sys_getVersion},
    {NULL, NULL}
};

void luaRegisterSysLib(lua_State* L) {
    lua_newtable(L);
    luaL_setfuncs(L, Sys_functions, 0);
    lua_setglobal(L, "Sys");
}
