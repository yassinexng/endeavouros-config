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
