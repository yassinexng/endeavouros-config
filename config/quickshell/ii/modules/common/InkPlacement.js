// ShellScreen dimensions and layer-shell reservations are already logical pixels.
function place(screen, requested, zone, gap) {
    const edge = ['right', 'top', 'bottom'].includes(requested) ? requested : 'left'
    const horizontal = edge === 'top' || edge === 'bottom'
    const dx = edge === 'left' ? 1 : edge === 'right' ? -1 : 0
    const dy = edge === 'top' ? 1 : edge === 'bottom' ? -1 : 0
    const scale = screen?.devicePixelRatio || 1
    const width = Math.max(1, (screen?.width || 1) - (horizontal ? 0 : zone))
    const height = Math.max(1, (screen?.height || 1) - (horizontal ? zone : 0))
    return {edge, horizontal, zone, gap, dx, dy, scale, width, height,
            x: dx > 0 ? zone : 0, y: dy > 0 ? zone : 0,
            popupWidth: Math.max(1, Math.min(Math.floor(420 / scale), width - 2 * gap)),
            popupHeight: Math.max(1, Math.min(Math.floor(900 / scale), height - 2 * gap))}
}

function pageFor(index, count) {
    return Math.floor(Math.max(0, index) / count)
}

function panelSize(dock, width, height) {
    const fit = Math.min(1, dock.popupWidth / width)
    const contentHeight = Math.ceil(height * fit)
    return {width: Math.min(width, dock.popupWidth), fit, contentHeight,
            height: Math.max(1, Math.min(contentHeight, dock.popupHeight))}
}

function stripLayout(dock, count, pages, gutter) {
    const n = Math.max(1, count)
    const footer = pages > 1 ? 40 : 16
    const width = dock.width - 2 * dock.gap - 12
    const height = dock.height - 2 * dock.gap - footer
    const across = dock.horizontal
    const scale = Math.min(168 / 148, width / (206 * (across ? n : 1)),
        height / (148 * (across ? 1 : n)),
        (gutter - (across ? footer : 12) - dock.gap) / (across ? 148 : 206))
    return {scale, step: scale * (across ? 206 : 148),
        width: Math.ceil(scale * 206 * (across ? n : 1)) + 12,
        height: Math.ceil(scale * 148 * (across ? 1 : n)) + footer}
}
