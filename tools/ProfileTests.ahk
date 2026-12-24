#Requires AutoHotkey v2.0
#Include ..\profile.ahk
Check(ok, label) {
    if !ok
        throw Error(label)
}
root := A_Temp "\ADBot-profile-test-" DllCall("GetCurrentProcessId") "-" A_TickCount
DirCreate(root)
try {
    old := root "\old.ini", saved := root "\backup\raid.ini", fresh := root "\new.ini"
    for key in ["quests", "loadouts"] {
        path := root "\defaults.ini"
        Check(ProfileDefaultOn(path, key) = "1", key " missing")
        for value in ["", "0", "1"] {
            IniWrite(value, path, "raid", key)
            Check(ProfileDefaultOn(path, key) = (value = "" ? "1" : value), key " stored " value)
        }
    }
    id := "abcde12345678901", other := "1234567890abcdef"
    IniWrite(id, old, "ui", "botId")
    IniWrite("57", old, "stats", "dimRunsTotal")
    IniWrite("test", old, "raid", "mode")
    ProfileSave(old, saved)
    Check(ProfileId(saved) = id, "initial backup")
    IniWrite("61", old, "stats", "dimRunsTotal")
    ProfileSave(old, saved)
    Check(IniRead(saved,"stats","dimRunsTotal") = "61", "refresh")
    Check(ProfileCopy(old, fresh), "manual import")
    FileDelete(fresh)
    ProfileRestore(fresh, saved, false)
    Check(ProfileId(fresh) = id && IniRead(fresh,"stats","dimRunsTotal") = "61" && IniRead(fresh,"raid","mode") = "test", "restore")
    IniWrite(other, fresh, "ui", "botId")
    ProfileRestore(fresh, saved, false)
    Check(ProfileId(fresh) = other, "existing local profile")
    ProfileSave(fresh, saved)
    Check(ProfileId(saved) = id && ProfileId(root "\backup\" other ".ini") = other, "separate IDs")
    FileDelete(old)
    FileAppend("broken", old)
    Check(!ProfileCopy(old, saved, true) && ProfileId(saved) = id, "reject invalid source")
    FileAppend("Profile tests PASS", "*")
} finally {
    DirDelete(root, true)
}
