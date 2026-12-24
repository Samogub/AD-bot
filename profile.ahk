; The local INI stays authoritative. Restore before the first IniRead or BotId().
ProfileDefaultOn(path, key) {
    value := Trim(IniRead(path, "raid", key, "1"))
    return value = "" ? "1" : value
}

ProfileId(path) {
    id := IniRead(path, "ui", "botId", "")
    return RegExMatch(id, "^[0-9a-f]{16}$") ? id : ""
}

ProfileCopy(src, dst, replace := false) {
    tmp := dst "." DllCall("GetCurrentProcessId") ".tmp"
    try {
        SplitPath(dst, , &folder)
        DirCreate(folder)
        FileCopy(src, tmp, true)
        if !ProfileId(tmp) || ProfileId(tmp) != ProfileId(src) || FileGetSize(tmp) != FileGetSize(src)
            return false
        FileMove(tmp, dst, replace)
        return true
    } catch {
        return false
    } finally {
        try FileDelete(tmp)
    }
}

ProfileSave(src, dst, *) {
    ; OnExit must always return zero, even when the backup succeeds.
    try {
        id := ProfileId(src)
        if id = ""
            return 0
        if FileExist(dst) && ProfileId(dst) != id {
            ; A second installation must never replace a different player's recovery copy.
            SplitPath(dst, , &folder)
            dst := folder "\" id ".ini"
        }
        if !ProfileCopy(src, dst, true)
            OutputDebug("AD Bot: profile backup failed")
    }
    return 0
}

ProfileRestore(localIni, backup, interactive) {
    if FileExist(localIni)
        return
    source := backup
    if !FileExist(source) {
        if !interactive || MsgBox("Do you have an older AD Bot folder? Choose Yes to import its raid.ini (settings, ID and statistics), or No to start fresh.", "AD Bot - first start", "YesNo Default2 Iconi") != "Yes"
            return
        source := FileSelect(1, , "Choose your own previous AD Bot raid.ini", "Settings (*.ini)")
        if !source {
            MsgBox("Import cancelled. Start AD Bot again to retry.")
            ExitApp()
        }
    }
    if !ProfileCopy(source, localIni) {
        MsgBox("Could not restore raid.ini. No new profile was created. Check the file and folder permissions, then try again.", "AD Bot", "Icon!")
        ExitApp()
    }
}
