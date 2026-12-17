.pragma library

// Formatting and icon helpers shared by the file manager views.

function basename(path) {
    const value = String(path || "");
    if (value === "/")
        return "/";
    const trimmed = value.replace(/\/+$/, "");
    const idx = trimmed.lastIndexOf("/");
    return idx === -1 ? trimmed : trimmed.slice(idx + 1);
}

function dirname(path) {
    const value = String(path || "/");
    if (value === "/" || value.length === 0)
        return "/";
    const trimmed = value.replace(/\/+$/, "");
    const idx = trimmed.lastIndexOf("/");
    if (idx <= 0)
        return "/";
    return trimmed.slice(0, idx);
}

function joinPath(dir, name) {
    const base = String(dir || "").replace(/\/+$/, "");
    return (base.length === 0 ? "" : base) + "/" + String(name || "");
}

function parentOfRel(rel) {
    const value = String(rel || "");
    const idx = value.lastIndexOf("/");
    return idx > 0 ? value.slice(0, idx) : "";
}

function fileUrl(path) {
    const parts = String(path || "").split("/");
    return "file://" + parts.map(part => encodeURIComponent(part)).join("/");
}

function formatSize(bytes) {
    let value = Number(bytes) || 0;
    if (value < 0)
        value = 0;
    if (value < 1024)
        return Math.round(value) + " B";
    const units = ["KB", "MB", "GB", "TB", "PB"];
    let unit = -1;
    do {
        value /= 1024;
        unit += 1;
    } while (value >= 1024 && unit < units.length - 1);
    const digits = value >= 100 ? 0 : (value >= 10 ? 1 : 2);
    return value.toFixed(digits).replace(/\.0+$/, "") + " " + units[unit];
}

function pad2(number) {
    return number < 10 ? "0" + number : String(number);
}

function formatDate(seconds) {
    const value = Number(seconds) || 0;
    if (value <= 0)
        return "—";
    const date = new Date(value * 1000);
    const now = new Date();
    const time = pad2(date.getHours()) + ":" + pad2(date.getMinutes());
    const sameDay = date.getFullYear() === now.getFullYear()
        && date.getMonth() === now.getMonth()
        && date.getDate() === now.getDate();
    if (sameDay)
        return "Today, " + time;
    const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
    if (date.getFullYear() === yesterday.getFullYear()
        && date.getMonth() === yesterday.getMonth()
        && date.getDate() === yesterday.getDate())
        return "Yesterday, " + time;
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    const day = date.getDate() + " " + months[date.getMonth()];
    if (date.getFullYear() === now.getFullYear())
        return day + ", " + time;
    return day + " " + date.getFullYear();
}

function kindIcon(kind, isDir, isSymlink, broken) {
    if (broken)
        return "link_off";
    if (isDir)
        return "folder";
    switch (kind) {
    case "image":
        return "image";
    case "video":
        return "movie";
    case "audio":
        return "music_note";
    case "pdf":
        return "picture_as_pdf";
    case "archive":
        return "folder_zip";
    case "spreadsheet":
        return "table_chart";
    case "presentation":
        return "slideshow";
    case "document":
        return "description";
    case "code":
        return "code";
    case "text":
        return "notes";
    case "font":
        return "font_download";
    case "disk":
        return "album";
    case "desktop":
        return "install_desktop";
    case "executable":
        return "terminal";
    default:
        return isSymlink ? "link" : "draft";
    }
}

function kindLabel(kind, isDir) {
    if (isDir)
        return "Folder";
    switch (kind) {
    case "image":
        return "Image";
    case "video":
        return "Video";
    case "audio":
        return "Audio";
    case "pdf":
        return "PDF document";
    case "archive":
        return "Archive";
    case "spreadsheet":
        return "Spreadsheet";
    case "presentation":
        return "Presentation";
    case "document":
        return "Document";
    case "code":
        return "Source code";
    case "text":
        return "Text file";
    case "font":
        return "Font";
    case "disk":
        return "Disk image";
    case "desktop":
        return "Desktop entry";
    case "executable":
        return "Executable";
    default:
        return "File";
    }
}

function isTextKind(kind, mime) {
    if (kind === "code" || kind === "text" || kind === "document")
        return true;
    return String(mime || "").indexOf("text/") === 0;
}

function itemCount(count) {
    return count + (count === 1 ? " item" : " items");
}
