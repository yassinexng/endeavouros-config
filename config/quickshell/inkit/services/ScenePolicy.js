function activity(list, cmdline) {
    let recording = false, game = false;
    for (const line of list.split('\n')) {
        const match = /^(\d+) (wf-recorder|python[0-9.]*|gamelayer[.]py)$/.exec(line);
        if (!match) continue;
        if (match[2] === 'wf-recorder') recording = true;
        else if (!game) {
            const args = cmdline(match[1]).split('\0');
            game = /^[^ ]*python[0-9.]* [^ ]*gamelayer[.]py$/.test(args.slice(0, 2).join(' '))
                && /(^|\/)gamelayer[.]py$/.test(args[1]);
        }
    }
    return {recording, game};
}

function choose(prefs, state) {
    const modes = ['Standard', 'Development', 'Gaming', 'Music', 'Focus', 'Presentation', 'Battery']
    if (modes.includes(prefs.mode)) return [prefs.mode, 'Manual']
    if (state.sharing) return ['Presentation', 'Video capture']
    if (state.saver) return ['Battery', 'Power saver']
    if (state.game) return ['Gaming', 'Game layer']
    if (prefs.application && prefs.application === state.app) return ['Focus', 'Application']
    if (prefs.workspace > 0 && prefs.workspace === state.workspace) return ['Development', 'Workspace']
    if (state.battery) return ['Battery', 'On battery']
    if (state.music) return ['Music', 'Playback']
    return ['Standard', 'Automatic']
}
