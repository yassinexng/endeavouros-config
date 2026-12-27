const idleSeconds = 30;

function isIdleOnAc(idle, batteryKnown, onBattery, plugged, charging) {
    return idle && batteryKnown && !onBattery && plugged && !charging;
}

function isAllowed(optIn, backend, degraded) {
    return optIn && backend && !degraded;
}

function canStart(safe, balanced, holds, running) {
    return safe && balanced && holds === 0 && !running;
}
