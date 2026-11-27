import ctypes
import logging
import msvcrt
import os
import sys
import tempfile
from ctypes import wintypes
from pathlib import Path

assert sys.platform == "win32"

logger = logging.getLogger(__name__)

SYSTEM_EXTENDED_HANDLE_INFORMATION = 64
STATUS_INFO_LENGTH_MISMATCH = 0xC0000004
PROCESS_DUP_HANDLE = 0x0040
PROCESS_QUERY_LIMITED_INFORMATION = 0x1000
DUPLICATE_SAME_ACCESS = 0x2
FILE_TYPE_DISK = 1
TH32CS_SNAPPROCESS = 0x2
PIPE_ACCESS_MASKS = frozenset((0x0012019F, 0x001A019F, 0x00120189, 0x00100000))
MAX_BUFFER = 256 * 1024 * 1024
MAX_HANDLES = 20_000
STREAMING_APPS = (
    "spotify",
    "chrome",
    "msedge",
    "firefox",
    "opera",
    "brave",
    "vivaldi",
    "deezer",
    "tidal",
    "amazon",
    "applemusic",
    "itunes",
    "discord",
    "youtube",
    "soundcloud",
    "riotclient",
    "cyberpunk-radio",
)

ntdll = ctypes.WinDLL("ntdll")
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)


class HandleEntry(ctypes.Structure):
    _fields_ = (
        ("object", ctypes.c_void_p),
        ("pid", ctypes.c_size_t),
        ("handle", ctypes.c_size_t),
        ("access", wintypes.ULONG),
        ("backtrace", wintypes.USHORT),
        ("type_index", wintypes.USHORT),
        ("attributes", wintypes.ULONG),
        ("reserved", wintypes.ULONG),
    )


class ProcessEntry(ctypes.Structure):
    _fields_ = (
        ("size", wintypes.DWORD),
        ("usage", wintypes.DWORD),
        ("pid", wintypes.DWORD),
        ("heap", ctypes.c_size_t),
        ("module", wintypes.DWORD),
        ("threads", wintypes.DWORD),
        ("parent", wintypes.DWORD),
        ("priority", wintypes.LONG),
        ("flags", wintypes.DWORD),
        ("exe", wintypes.WCHAR * 260),
    )


ntdll.NtQuerySystemInformation.argtypes = (
    wintypes.ULONG,
    ctypes.c_void_p,
    wintypes.ULONG,
    ctypes.POINTER(wintypes.ULONG),
)
ntdll.NtQuerySystemInformation.restype = wintypes.LONG
kernel32.OpenProcess.argtypes = (wintypes.DWORD, wintypes.BOOL, wintypes.DWORD)
kernel32.OpenProcess.restype = wintypes.HANDLE
kernel32.GetCurrentProcess.restype = wintypes.HANDLE
kernel32.DuplicateHandle.argtypes = (
    wintypes.HANDLE,
    wintypes.HANDLE,
    wintypes.HANDLE,
    ctypes.POINTER(wintypes.HANDLE),
    wintypes.DWORD,
    wintypes.BOOL,
    wintypes.DWORD,
)
kernel32.GetFileType.argtypes = (wintypes.HANDLE,)
kernel32.GetFinalPathNameByHandleW.argtypes = (
    wintypes.HANDLE,
    wintypes.LPWSTR,
    wintypes.DWORD,
    wintypes.DWORD,
)
kernel32.CloseHandle.argtypes = (wintypes.HANDLE,)
kernel32.CreateToolhelp32Snapshot.argtypes = (wintypes.DWORD, wintypes.DWORD)
kernel32.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
kernel32.Process32FirstW.argtypes = (
    wintypes.HANDLE,
    ctypes.POINTER(ProcessEntry),
)
kernel32.Process32NextW.argtypes = (
    wintypes.HANDLE,
    ctypes.POINTER(ProcessEntry),
)
kernel32.QueryFullProcessImageNameW.argtypes = (
    wintypes.HANDLE,
    wintypes.DWORD,
    wintypes.LPWSTR,
    ctypes.POINTER(wintypes.DWORD),
)


def exe_name(app_id):
    name = (app_id or "").split("!", maxsplit=1)[0]
    name = name.replace("/", "\\").rsplit("\\", maxsplit=1)[-1].lower()
    return name if name.endswith(".exe") else name + ".exe"


def is_local_player(app_id):
    low = (app_id or "").lower()
    return bool(low) and not any(s in low for s in STREAMING_APPS)


def processes():
    snap = kernel32.CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0)
    if not snap or snap == wintypes.HANDLE(-1).value:
        return []
    out = []
    try:
        entry = ProcessEntry()
        entry.size = ctypes.sizeof(ProcessEntry)
        ok = kernel32.Process32FirstW(snap, ctypes.byref(entry))
        while ok:
            out.append((entry.pid, entry.exe.lower()))
            ok = kernel32.Process32NextW(snap, ctypes.byref(entry))
    finally:
        kernel32.CloseHandle(snap)
    return out


def pids_of(app_id):
    want = exe_name(app_id)
    return [pid for pid, exe in processes() if exe == want]


def _handles():
    size = 4 * 1024 * 1024
    while size <= MAX_BUFFER:
        buf = ctypes.create_string_buffer(size)
        need = wintypes.ULONG(0)
        status = ntdll.NtQuerySystemInformation(
            SYSTEM_EXTENDED_HANDLE_INFORMATION, buf, size, ctypes.byref(need)
        )
        if status & 0xFFFFFFFF == STATUS_INFO_LENGTH_MISMATCH:
            size = max(size * 2, need.value + 1024 * 1024)
            continue
        if status != 0:
            return []
        count = ctypes.c_size_t.from_buffer(buf).value
        offset = 2 * ctypes.sizeof(ctypes.c_size_t)
        if offset + count * ctypes.sizeof(HandleEntry) > size:
            return []
        return (HandleEntry * count).from_buffer(buf, offset)
    return []


def _path_of(handle):
    if kernel32.GetFileType(handle) != FILE_TYPE_DISK:
        return None
    buf = ctypes.create_unicode_buffer(1024)
    n = kernel32.GetFinalPathNameByHandleW(handle, buf, 1024, 0)
    if not 0 < n < 1024:
        return None
    path = buf.value
    if path.startswith("\\\\?\\UNC\\"):
        return "\\\\" + path[8:]
    return path[4:] if path.startswith("\\\\?\\") else path


def _file_type_index(entries, mine, probe):
    for e in entries:
        if e.pid == mine and e.handle == probe:
            return e.type_index
    return None


def image_dir(pid):
    proc = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, pid)
    if not proc:
        return None
    try:
        buf = ctypes.create_unicode_buffer(1024)
        n = wintypes.DWORD(1024)
        if kernel32.QueryFullProcessImageNameW(proc, 0, buf, ctypes.byref(n)):
            return str(Path(buf.value).parent)
        return None
    finally:
        kernel32.CloseHandle(proc)


def open_files(pids, exts=None):
    pids = set(pids)
    if not pids:
        return []
    with tempfile.TemporaryFile() as probe_file:
        probe = msvcrt.get_osfhandle(probe_file.fileno())
        entries = _handles()
        file_type = _file_type_index(entries, os.getpid(), probe)
        mine = kernel32.GetCurrentProcess()
        procs: dict[int, int] = {}
        out = []
        try:
            seen = 0
            for e in entries:
                if e.pid not in pids:
                    continue
                if file_type is not None and e.type_index != file_type:
                    continue
                if e.access in PIPE_ACCESS_MASKS:
                    continue
                seen += 1
                if seen > MAX_HANDLES:
                    break
                proc = procs.get(e.pid)
                if proc is None:
                    proc = kernel32.OpenProcess(
                        PROCESS_DUP_HANDLE, False, e.pid
                    )
                    procs[e.pid] = proc or 0
                if not proc:
                    continue
                dup = wintypes.HANDLE()
                if not kernel32.DuplicateHandle(
                    proc,
                    e.handle,
                    mine,
                    ctypes.byref(dup),
                    0,
                    False,
                    DUPLICATE_SAME_ACCESS,
                ):
                    continue
                try:
                    path = _path_of(dup)
                finally:
                    kernel32.CloseHandle(dup)
                if path and (
                    exts is None or os.path.splitext(path)[1].lower() in exts
                ):
                    out.append(path)
        finally:
            for proc in procs.values():
                if proc:
                    kernel32.CloseHandle(proc)
        return out


def player_files(app_id, exts):
    if not is_local_player(app_id):
        return [], []
    try:
        pids = pids_of(app_id)
        dirs = [d for d in (image_dir(p) for p in pids) if d]
        return open_files(pids, exts), dirs
    except (OSError, ValueError):
        logger.debug("player_files failed", exc_info=True)
        return [], []
