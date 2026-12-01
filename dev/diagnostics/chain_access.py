import os
import subprocess
import sys
from pathlib import Path

import ntsecuritycon
import win32con
import win32file

target = Path(sys.argv[1])
print(subprocess.run(["whoami", "/user", "/groups"], capture_output=True, text=True).stdout)
current = Path(target.anchor)
for part in target.parts[1:]:
    current /= part
    try:
        handle = win32file.CreateFile(
            os.fspath(current),
            ntsecuritycon.FILE_READ_ATTRIBUTES | ntsecuritycon.READ_CONTROL,
            win32con.FILE_SHARE_READ | win32con.FILE_SHARE_WRITE,
            None,
            win32con.OPEN_EXISTING,
            win32file.FILE_FLAG_OPEN_REPARSE_POINT | win32con.FILE_FLAG_BACKUP_SEMANTICS,
            None,
        )
        handle.Close()
        print("open ok    ", current)
    except Exception as error:
        print("open failed", current, error)
