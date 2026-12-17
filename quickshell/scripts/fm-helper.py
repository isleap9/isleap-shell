#!/usr/bin/env python3
"""Filesystem backend for the isleap-shell file manager.

Invoked by quickshell/services/FileManager.qml as
    python3 fm-helper.py <op> [args...]
and prints one JSON object to stdout. Arguments are passed as separate argv
entries (never through a shell), so names with spaces or quotes are safe.
"""

import json
import mimetypes
import os
import re
import shutil
import stat
import subprocess
import sys
import tarfile
import time
import urllib.parse
import zipfile

HOME = os.path.expanduser("~")
TRASH_FILES = os.path.join(HOME, ".local", "share", "Trash", "files")
TRASH_INFO = os.path.join(HOME, ".local", "share", "Trash", "info")

IMAGE_EXT = {"png", "jpg", "jpeg", "webp", "bmp", "gif", "svg", "ico", "tif", "tiff", "avif", "heic", "jfif"}
VIDEO_EXT = {"mp4", "mkv", "webm", "mov", "avi", "m4v", "flv", "wmv", "mpg", "mpeg", "3gp", "ts", "ogv"}
AUDIO_EXT = {"mp3", "flac", "wav", "ogg", "opus", "m4a", "aac", "wma", "mid", "midi", "aiff"}
ARCHIVE_EXT = {"zip", "rar", "7z", "tar", "gz", "bz2", "xz", "zst", "tgz", "tbz2", "txz", "lz4", "jar"}
CODE_EXT = {"qml", "js", "mjs", "ts", "tsx", "jsx", "py", "sh", "bash", "zsh", "fish", "c", "h", "cpp", "hpp", "cc",
            "rs", "go", "lua", "java", "kt", "rb", "php", "pl", "cs", "swift", "html", "htm", "css", "scss", "sass",
            "json", "yaml", "yml", "toml", "xml", "ini", "conf", "cfg", "sql", "md", "lua", "nix", "cmake", "make"}
DOC_EXT = {"pdf", "doc", "docx", "odt", "rtf", "tex", "epub"}
SHEET_EXT = {"xls", "xlsx", "ods", "csv", "tsv", "numbers"}
SLIDE_EXT = {"ppt", "pptx", "odp", "key"}
FONT_EXT = {"ttf", "otf", "woff", "woff2"}
DISK_EXT = {"iso", "img", "dmg", "qcow2", "vdi", "vmdk"}
PSEUDO_FS = {"proc", "sysfs", "tmpfs", "devtmpfs", "devpts", "cgroup", "cgroup2", "pstore", "debugfs", "tracefs",
             "securityfs", "configfs", "fusectl", "mqueue", "hugetlbfs", "autofs", "binfmt_misc", "efivarfs",
             "ramfs", "rpc_pipefs", "nsfs", "bpf", "squashfs", "fuse.portal", "fuse.gvfsd-fuse"}


def emit(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=True) + "\n")
    sys.stdout.flush()


def expand(path):
    return os.path.abspath(os.path.expanduser(str(path)))


def is_in_trash(path):
    return path == TRASH_FILES or path.startswith(TRASH_FILES + "/")


def ext_of(name):
    if name.startswith(".") and name.count(".") == 1:
        return ""
    return name.rsplit(".", 1)[1].lower() if "." in name else ""


def mime_of(name, is_dir):
    if is_dir:
        return "inode/directory"
    mime, _ = mimetypes.guess_type(name)
    return mime or "application/octet-stream"


def classify(name, is_dir, mode, mime):
    if is_dir:
        return "folder"
    ext = ext_of(name)
    if ext in IMAGE_EXT or mime.startswith("image/"):
        return "image"
    if ext in VIDEO_EXT or mime.startswith("video/"):
        return "video"
    if ext in AUDIO_EXT or mime.startswith("audio/"):
        return "audio"
    if ext == "pdf":
        return "pdf"
    if ext in ARCHIVE_EXT:
        return "archive"
    if ext in SHEET_EXT:
        return "spreadsheet"
    if ext in SLIDE_EXT:
        return "presentation"
    if ext in DOC_EXT:
        return "document"
    if ext in FONT_EXT:
        return "font"
    if ext in DISK_EXT:
        return "disk"
    if ext == "desktop":
        return "desktop"
    if ext in CODE_EXT:
        return "code"
    if mime.startswith("text/"):
        return "text"
    if mode & 0o111:
        return "executable"
    return "file"


def make_entry(path, name, rel=None):
    try:
        lst = os.lstat(path)
    except OSError:
        return None
    is_link = stat.S_ISLNK(lst.st_mode)
    broken = False
    try:
        st = os.stat(path) if is_link else lst
    except OSError:
        st = lst
        broken = True
    is_dir = stat.S_ISDIR(st.st_mode) and not broken
    mode = st.st_mode
    mime = mime_of(name, is_dir)
    entry = {
        "name": name,
        "path": path,
        "isDir": is_dir,
        "isSymlink": is_link,
        "isHidden": name.startswith("."),
        "isExecutable": (not is_dir) and bool(mode & 0o111),
        "isReadOnly": not bool(mode & 0o200),
        "size": 0 if is_dir else int(st.st_size),
        "mtime": float(st.st_mtime),
        "mime": mime,
        "kind": classify(name, is_dir, mode, mime),
        "mode": stat.filemode(mode),
        "linkTarget": os.readlink(path) if is_link else "",
        "broken": broken,
    }
    if rel is not None:
        entry["rel"] = rel
    return entry


def read_user_dirs():
    values = {}
    cfg = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config")), "user-dirs.dirs")
    try:
        with open(cfg, "r", encoding="utf-8", errors="replace") as handle:
            for line in handle:
                line = line.strip()
                if not line.startswith("XDG_") or "_DIR=" not in line:
                    continue
                key, raw = line.split("=", 1)
                raw = raw.strip().strip('"').replace("$HOME", HOME)
                values[key[4:-4]] = raw
    except OSError:
        pass
    return values


def read_mounts():
    try:
        with open("/proc/mounts", "r", encoding="utf-8", errors="replace") as handle:
            lines = handle.readlines()
    except OSError:
        return []
    found = {}
    for line in lines:
        parts = line.split()
        if len(parts) < 3:
            continue
        dev = re.sub(r"\\([0-7]{3})", lambda m: chr(int(m.group(1), 8)), parts[0])
        mp = re.sub(r"\\([0-7]{3})", lambda m: chr(int(m.group(1), 8)), parts[1])
        fstype = parts[2]
        if fstype in PSEUDO_FS and not mp.startswith("/run/media/"):
            continue
        if mp != "/" and not mp.startswith(("/run/media/", "/media/", "/mnt/")):
            continue
        found[mp] = (dev, fstype)
    out = []
    for mp in sorted(found.keys(), key=lambda p: (p != "/", p)):
        dev, fstype = found[mp]
        if mp == "/":
            label, icon = "Root", "hard_drive"
        elif mp.startswith(("/run/media/", "/media/")):
            label, icon = os.path.basename(mp) or mp, "usb"
        else:
            label, icon = os.path.basename(mp) or mp, "hard_drive"
        out.append({"id": "mount:" + mp, "label": label, "path": mp, "icon": icon,
                    "device": dev, "fstype": fstype, "kind": "mount"})
    return out


def op_places(_args):
    os.makedirs(TRASH_FILES, exist_ok=True)
    os.makedirs(TRASH_INFO, exist_ok=True)
    user = read_user_dirs()
    labels = [("HOME", "Home", "home", None), ("DESKTOP", "Desktop", "desktop_windows", "Desktop"),
              ("DOCUMENTS", "Documents", "description", "Documents"), ("DOWNLOAD", "Downloads", "file_download", "Downloads"),
              ("PICTURES", "Pictures", "image", "Pictures"), ("MUSIC", "Music", "music_note", "Music"),
              ("VIDEOS", "Videos", "video_library", "Videos")]
    places = []
    for key, label, icon, fallback in labels:
        if key == "HOME":
            path = HOME
        else:
            path = user.get(key) or (os.path.join(HOME, fallback) if fallback else "")
        if path and os.path.isdir(path):
            places.append({"id": key.lower(), "label": label, "icon": icon, "path": path, "kind": "place"})
    places.append({"id": "trash", "label": "Trash", "icon": "delete", "path": TRASH_FILES, "kind": "trash"})
    return {"ok": True, "home": HOME, "places": places, "mounts": read_mounts()}


def op_list(args):
    path = expand(args[0])
    parent = os.path.dirname(path.rstrip("/")) or "/"
    if path != TRASH_FILES and not os.path.exists(path):
        return {"ok": False, "path": path, "parent": parent, "error": "This folder does not exist."}
    if os.path.isfile(path):
        return {"ok": False, "isFile": True, "path": path, "parent": parent, "error": "Not a folder."}
    entries = []
    try:
        with os.scandir(path) as it:
            for item in it:
                entry = make_entry(item.path, item.name)
                if entry is not None:
                    entries.append(entry)
    except FileNotFoundError:
        if path != TRASH_FILES:
            return {"ok": False, "path": path, "parent": parent, "error": "This folder does not exist."}
    except PermissionError:
        return {"ok": False, "path": path, "parent": parent, "error": "Permission denied."}
    except OSError as exc:
        return {"ok": False, "path": path, "parent": parent, "error": exc.strerror or str(exc)}
    entries.sort(key=lambda e: (not e["isDir"], e["name"].lower()))
    try:
        vfs = os.statvfs(path)
        total = vfs.f_blocks * vfs.f_frsize
        free = vfs.f_bavail * vfs.f_frsize
    except OSError:
        total = free = 0
    return {"ok": True, "path": path, "name": os.path.basename(path.rstrip("/")) or "/", "parent": parent,
            "entries": entries, "spaceTotal": total, "spaceFree": free, "inTrash": is_in_trash(path),
            "home": HOME, "trash": TRASH_FILES}


def op_search(args):
    root = expand(args[0])
    query = str(args[1]).strip().lower() if len(args) > 1 else ""
    include_hidden = len(args) > 2 and args[2] == "1"
    limit = int(args[3]) if len(args) > 3 else 250
    if not query:
        return {"ok": True, "root": root, "results": [], "truncated": False}
    if not os.path.isdir(root):
        return {"ok": False, "root": root, "results": [], "error": "This folder does not exist."}
    results = []
    stack = [(root, "", 0)]
    scanned = 0
    started = time.monotonic()
    truncated = False
    while stack:
        cur, rel_dir, depth = stack.pop()
        if time.monotonic() - started > 1.8 or scanned > 40000:
            truncated = True
            break
        try:
            with os.scandir(cur) as it:
                items = list(it)
        except OSError:
            continue
        scanned += len(items)
        for item in items:
            name = item.name
            hidden = name.startswith(".")
            rel = os.path.join(rel_dir, name) if rel_dir else name
            if query in name.lower() and (include_hidden or not hidden):
                entry = make_entry(item.path, name, rel)
                if entry is not None:
                    results.append(entry)
                    if len(results) >= limit:
                        truncated = True
                        break
            try:
                is_dir = item.is_dir(follow_symlinks=False)
            except OSError:
                is_dir = False
            if is_dir and depth < 12 and not hidden and not name.startswith("node_modules"):
                stack.append((item.path, rel, depth + 1))
        if len(results) >= limit:
            break
        stack.sort(key=lambda t: t[1], reverse=True)
    results.sort(key=lambda e: (e["rel"].lower().count("/"), e["rel"].lower()))
    return {"ok": True, "root": root, "results": results, "truncated": truncated}


def valid_name(name):
    return bool(name) and "/" not in name and "\x00" not in name and name not in (".", "..")


def op_mkdir(args):
    folder = expand(args[0])
    name = str(args[1]) if len(args) > 1 else ""
    if not valid_name(name):
        return {"ok": False, "error": "Invalid folder name."}
    target = os.path.join(folder, name)
    try:
        os.mkdir(target)
    except FileExistsError:
        return {"ok": False, "error": "A file or folder named \"" + name + "\" already exists."}
    except OSError as exc:
        return {"ok": False, "error": exc.strerror or str(exc)}
    return {"ok": True, "path": target}


def op_newfile(args):
    folder = expand(args[0])
    name = str(args[1]) if len(args) > 1 else ""
    if not valid_name(name):
        return {"ok": False, "error": "Invalid file name."}
    target = os.path.join(folder, name)
    try:
        with open(target, "x", encoding="utf-8"):
            pass
    except FileExistsError:
        return {"ok": False, "error": "A file or folder named \"" + name + "\" already exists."}
    except OSError as exc:
        return {"ok": False, "error": exc.strerror or str(exc)}
    return {"ok": True, "path": target}


def op_extract(args):
    archive = expand(args[0])
    dest_dir = expand(args[1])
    if not os.path.isfile(archive):
        return {"ok": False, "error": "Archive no longer exists."}
    if not os.path.isdir(dest_dir):
        return {"ok": False, "error": "Destination is not a folder."}
    name = os.path.basename(archive)
    base = name
    for suffix in (".tar.gz", ".tar.bz2", ".tar.xz", ".tar.zst", ".tgz", ".tbz2", ".txz", ".zip", ".tar", ".gz"):
        if name.lower().endswith(suffix):
            base = name[: -len(suffix)]
            break
    try:
        if zipfile.is_zipfile(archive):
            target = unique_dest(dest_dir, base or "extracted")
            with zipfile.ZipFile(archive) as zf:
                root = os.path.realpath(target)
                for member in zf.namelist():
                    resolved = os.path.realpath(os.path.join(target, member))
                    if resolved != root and not resolved.startswith(root + os.sep):
                        return {"ok": False, "error": "Archive contains unsafe paths."}
                os.makedirs(target)
                zf.extractall(target)
            return {"ok": True, "path": target}
        if tarfile.is_tarfile(archive):
            target = unique_dest(dest_dir, base or "extracted")
            os.makedirs(target)
            with tarfile.open(archive) as tf:
                try:
                    tf.extractall(target, filter="data")
                except TypeError:
                    tf.extractall(target)
            return {"ok": True, "path": target}
        return {"ok": False, "error": "Unsupported archive format."}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def op_rename(args):
    path = expand(args[0])
    name = str(args[1]) if len(args) > 1 else ""
    if not valid_name(name):
        return {"ok": False, "error": "Invalid name."}
    target = os.path.join(os.path.dirname(path), name)
    if target == path:
        return {"ok": True, "path": target}
    if os.path.lexists(target):
        return {"ok": False, "error": "A file or folder named \"" + name + "\" already exists."}
    try:
        os.rename(path, target)
    except OSError as exc:
        return {"ok": False, "error": exc.strerror or str(exc)}
    return {"ok": True, "path": target}


def unique_dest(dest_dir, name):
    target = os.path.join(dest_dir, name)
    if not os.path.lexists(target):
        return target
    if name.startswith(".") and name.count(".") == 1:
        base, ext = name, ""
    else:
        base, ext = os.path.splitext(name)
    index = 1
    while True:
        candidate = os.path.join(dest_dir, "%s (%d)%s" % (base, index, ext))
        if not os.path.lexists(candidate):
            return candidate
        index += 1


def op_copy(args):
    dest_dir = expand(args[0])
    sources = [expand(a) for a in args[1:]]
    if not os.path.isdir(dest_dir):
        return {"ok": False, "done": [], "errors": ["Destination is not a folder."]}
    done, errors = [], []
    real_dest = os.path.realpath(dest_dir)
    for src in sources:
        name = os.path.basename(src.rstrip("/")) or src
        if not os.path.lexists(src):
            errors.append(name + ": no longer exists")
            continue
        real_src = os.path.realpath(src)
        if os.path.isdir(src) and not os.path.islink(src) and (real_dest == real_src or real_dest.startswith(real_src + "/")):
            errors.append(name + ": cannot copy a folder into itself")
            continue
        target = unique_dest(dest_dir, name)
        try:
            if os.path.islink(src):
                os.symlink(os.readlink(src), target)
            elif os.path.isdir(src):
                shutil.copytree(src, target, symlinks=True)
            else:
                shutil.copy2(src, target)
            done.append(target)
        except OSError as exc:
            errors.append(name + ": " + (exc.strerror or str(exc)))
    return {"ok": not errors, "done": done, "errors": errors, "dest": dest_dir}


def op_move(args):
    dest_dir = expand(args[0])
    sources = [expand(a) for a in args[1:]]
    if not os.path.isdir(dest_dir):
        return {"ok": False, "done": [], "errors": ["Destination is not a folder."]}
    done, errors = [], []
    for src in sources:
        name = os.path.basename(src.rstrip("/")) or src
        if not os.path.lexists(src):
            errors.append(name + ": no longer exists")
            continue
        if os.path.dirname(src) == dest_dir:
            continue
        target = unique_dest(dest_dir, name)
        try:
            shutil.move(src, target)
            done.append(target)
        except OSError as exc:
            errors.append(name + ": " + (exc.strerror or str(exc)))
    return {"ok": not errors, "done": done, "errors": errors, "dest": dest_dir}


def trash_with(tool, path):
    """Run one trash tool; return (ok, message)."""
    if not shutil.which(tool):
        return False, tool + " not found"
    cmd = [tool, "trash", "--", path] if tool == "gio" else [tool, "--", path]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.SubprocessError) as exc:
        return False, str(exc)
    if proc.returncode == 0:
        return True, ""
    text = (proc.stderr or proc.stdout or "could not move to Trash").strip()
    return False, text.splitlines()[-1] if text else "could not move to Trash"


def op_trash(args):
    if not shutil.which("gio") and not shutil.which("trash-put"):
        return {"ok": False, "done": [], "errors": ["neither gio nor trash-put is installed"]}
    done, errors = [], []
    for raw in args:
        path = expand(raw)
        name = os.path.basename(path.rstrip("/")) or path
        if not os.path.lexists(path):
            errors.append(name + ": no longer exists")
            continue
        if is_in_trash(path):
            errors.append(name + ": already in Trash")
            continue
        ok, msg = trash_with("gio", path)
        if not ok and os.path.lexists(path):
            ok, msg = trash_with("trash-put", path)
        if ok:
            done.append(path)
        else:
            errors.append(name + ": " + msg)
    return {"ok": not errors, "done": done, "errors": errors}


def op_delete(args):
    done, errors = [], []
    for raw in args:
        path = expand(raw)
        name = os.path.basename(path.rstrip("/")) or path
        if path in ("/", HOME):
            errors.append(name + ": refusing to delete this folder")
            continue
        if not os.path.lexists(path):
            errors.append(name + ": no longer exists")
            continue
        try:
            if os.path.islink(path) or not os.path.isdir(path):
                os.unlink(path)
            else:
                shutil.rmtree(path)
            done.append(path)
        except OSError as exc:
            errors.append(name + ": " + (exc.strerror or str(exc)))
    return {"ok": not errors, "done": done, "errors": errors}


def op_restore(args):
    if not os.path.isdir(TRASH_FILES):
        return {"ok": False, "done": [], "errors": ["Trash is empty."]}
    done, errors = [], []
    for raw in args:
        path = expand(raw)
        name = os.path.basename(path.rstrip("/")) or path
        if not path.startswith(TRASH_FILES + "/"):
            errors.append(name + ": not in Trash")
            continue
        info_path = os.path.join(TRASH_INFO, name + ".trashinfo")
        original = ""
        try:
            with open(info_path, "r", encoding="utf-8", errors="replace") as handle:
                for line in handle:
                    if line.startswith("Path="):
                        original = urllib.parse.unquote(line.strip()[5:])
                        break
        except OSError:
            errors.append(name + ": missing Trash metadata")
            continue
        if not original:
            errors.append(name + ": missing original path")
            continue
        dest_dir = os.path.dirname(original)
        try:
            os.makedirs(dest_dir, exist_ok=True)
            target = unique_dest(dest_dir, os.path.basename(original))
            shutil.move(path, target)
            try:
                os.unlink(info_path)
            except OSError:
                pass
            done.append(target)
        except OSError as exc:
            errors.append(name + ": " + (exc.strerror or str(exc)))
    return {"ok": not errors, "done": done, "errors": errors}


def op_emptytrash(_args):
    removed, errors = 0, []
    for base in (TRASH_FILES, TRASH_INFO):
        if not os.path.isdir(base):
            continue
        try:
            with os.scandir(base) as it:
                for item in it:
                    try:
                        if item.is_dir(follow_symlinks=False):
                            shutil.rmtree(item.path)
                        else:
                            os.unlink(item.path)
                        removed += 1
                    except OSError as exc:
                        errors.append(item.name + ": " + (exc.strerror or str(exc)))
        except OSError as exc:
            errors.append(exc.strerror or str(exc))
    return {"ok": not errors, "removed": removed, "errors": errors}


def op_readtext(args):
    path = expand(args[0])
    limit = int(args[1]) if len(args) > 1 else 32768
    limit = max(256, min(limit, 200000))
    if not os.path.isfile(path):
        return {"ok": False, "error": "Not a file."}
    try:
        size = os.path.getsize(path)
        with open(path, "rb") as handle:
            data = handle.read(limit + 1)
    except OSError as exc:
        return {"ok": False, "error": exc.strerror or str(exc)}
    truncated = len(data) > limit
    data = data[:limit]
    binary = b"\x00" in data
    if not binary and data:
        control = sum(1 for b in data if b < 9 or (13 < b < 32))
        binary = control / len(data) > 0.1
    if binary:
        return {"ok": True, "binary": True, "text": "", "truncated": truncated, "size": size}
    text = data.decode("utf-8", errors="replace")
    return {"ok": True, "binary": False, "text": text, "truncated": truncated, "size": size}


OPS = {
    "places": op_places,
    "list": op_list,
    "search": op_search,
    "mkdir": op_mkdir,
    "newfile": op_newfile,
    "extract": op_extract,
    "rename": op_rename,
    "copy": op_copy,
    "move": op_move,
    "trash": op_trash,
    "delete": op_delete,
    "restore": op_restore,
    "emptytrash": op_emptytrash,
    "readtext": op_readtext,
}


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in OPS:
        emit({"ok": False, "error": "unknown operation"})
        return
    try:
        emit(OPS[sys.argv[1]](sys.argv[2:]))
    except Exception as exc:  # keep the QML side on a JSON error path
        emit({"ok": False, "error": str(exc)})


if __name__ == "__main__":
    main()
