function matches(label, query) {
    return String(label ?? '').toLowerCase().includes(query.trim().toLowerCase())
}

function commands(query, actions) {
    const input = query.slice(1).trimStart()
    return actions.filter(a => a.action.startsWith(input) || input.startsWith(a.action + ' '))
        .map(a => ({ name: '>' + (input.includes(' ') ? input : a.action),
                    execute: () => a.execute(input.slice(a.action.length).trimStart()) }))
}

function history(groups, query, discard, invoke) {
    const rows = []
    for (const app of Object.keys(groups)) {
        for (const n of groups[app].notifications) {
            const id = n.notificationId
            const label = `${app} · ${n.urgency} · #${id}`
            if (!matches(label, query)) continue
            rows.push({ name: `Dismiss ${label}`, execute: () => discard(id) })
            for (const action of n.actions)
                rows.push({ name: `${action.text} · ${label}`, execute: () => invoke(id, action.identifier) })
        }
    }
    return rows
}

function preview(enabled, label) {
    return enabled === '0' ? 'Preview: ' + label : ''
}
