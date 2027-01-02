extends RefCounted
## Files contain completed observations only. The native codec checks both
## versions, all counters, window bounds and the complete payload checksum.
var path := "user://opponent.mem"
var status := ""
var protected_file := false


func inspect_file(file_name: String, target) -> String:
    if not FileAccess.file_exists(file_name):
        return "missing"
    var file := FileAccess.open(file_name,FileAccess.READ)
    if not file:
        return "unreadable"
    if file.get_length() > 16384:
        return "oversized"
    var bytes := file.get_buffer(file.get_length())
    for b in bytes:
        if b != 10 and (b < 32 or b > 126):
            return "invalid"
    return target.restore_memory(bytes.get_string_from_ascii())


func restore(target) -> void:
    status = ""
    protected_file = false
    var found := false
    for suffix in ["",".bak",".tmp"]:
        var result := inspect_file(path+suffix,target if not found else MinusOneEncounter.new())
        if result in ["unreadable","unsupported","oversized"]:
            protected_file = true
        if result == "ok" and not found:
            found = true
            if suffix != "":
                status = "Recovered opponent memory"
        elif result == "invalid" and not found:
            status = "Damaged memory · starting fresh"
    if protected_file:
        status = "Unreadable or newer memory · saving disabled"


func write_checked(filename: String, data: String) -> bool:
    var file := FileAccess.open(filename,FileAccess.WRITE)
    if not file:
        return false
    file.store_string(data)
    file.close()
    var check := MinusOneEncounter.new()
    return inspect_file(filename,check) == "ok" and check.memory_text() == data


func save(target) -> bool:
    if protected_file:
        return false
    var data: String = target.memory_text()
    if data.is_empty():
        return false
    status = "Memory save failed · session only"
    var previous := MinusOneEncounter.new()
    var result := inspect_file(path,previous)
    if result not in ["ok","invalid","missing"]:
        return false
    # Keep a validated backup before replacing the primary. On the first
    # save, both copies contain the same completed run.
    var backup_state := inspect_file(path+".bak",MinusOneEncounter.new())
    if backup_state not in ["ok","invalid","missing"]:
        return false
    if result == "ok" or backup_state != "ok":
        var backup: String = previous.memory_text() if result == "ok" else data
        if not write_checked(path+".bak.tmp",backup):
            return false
        if DirAccess.rename_absolute(path+".bak.tmp",path+".bak") != OK:
            return false
    if not write_checked(path+".tmp",data):
        return false
    if DirAccess.rename_absolute(path+".tmp",path) != OK:
        return false
    status = ""
    return true


func clear(target) -> bool:
    if not target.forget():
        return false
    for suffix in [".bak.tmp",".tmp",".bak",""]:
        var filename: String = path+suffix
        if FileAccess.file_exists(filename) and DirAccess.remove_absolute(filename) != OK:
            status = "Memory reset incomplete · check file permissions"
            return false
    protected_file = false
    status = "Opponent memory erased"
    return true
