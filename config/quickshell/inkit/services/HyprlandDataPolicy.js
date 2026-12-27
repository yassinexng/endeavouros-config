const ignoredEvents = ["windowtitle", "activewindow", "openlayer", "closelayer", "screencast", "submap", "activelayout"];

function isIgnored(name) {
    return ignoredEvents.includes(name);
}

function normalizedAddress(address) {
    if (address === null || address === undefined) return "";
    const text = String(address).trim();
    return text.startsWith("0x") || text.startsWith("0X") ? text.slice(2) : text;
}

function addressKey(address) {
    const normalized = normalizedAddress(address);
    return normalized ? `0x${normalized}` : "";
}

function actionFor(name, address, lastActiveAddress) {
    if (isIgnored(name)) return "ignore";
    if (name === "windowtitlev2")
        return normalizedAddress(address) ? "title" : "ignore";
    if (name === "activewindowv2") {
        const active = normalizedAddress(address);
        return active !== normalizedAddress(lastActiveAddress) ? "refresh" : "ignore";
    }
    return "coalesce";
}

function windowTitleUpdate(parsed) {
    if (!parsed || parsed.length < 2) return null;
    const address = addressKey(parsed[0]);
    return address ? {address: address, title: parsed[1]} : null;
}

function shouldSchedule(alreadyScheduled) {
    return !alreadyScheduled;
}

function queueOrStart(running) {
    return running ? "queue" : "start";
}

function shouldRerun(running, pendingRefresh) {
    return !!pendingRefresh && !running;
}
