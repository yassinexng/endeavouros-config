#!/usr/bin/env python3
import json, subprocess, re
def run(*a, t=6):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=t).stdout
    except Exception:
        return ""
ts = json.loads(run("tailscale", "status", "--json") or "{}")
nodes = [ts.get("Self", {})] + list((ts.get("Peer") or {}).values())
by_tag = {}
for n in nodes:
    for tag in n.get("Tags") or []:
        by_tag[tag] = bool(n.get("Online"))
phone = "●" if by_tag.get("tag:phone") else "○"
desk = "●" if by_tag.get("tag:desktop") else "○"
local = 'online' if ts.get('BackendState') == 'Running' and ts.get('Self',{}).get('Online') else 'offline'
active = run('wg','show','interfaces').split()
vpn = 'unverified' if set(active) & {'proton','phonevpn'} else 'off'
route = run("ip", "route")
m = re.search(r'^default (?:via \S+ )?dev (\S+)', route, re.M)
via = m.group(1) if m else 'none'
meter = run('nmcli','-g','GENERAL.METERED','device','show',via).strip() if m else '?'
internet = run('nmcli','-g','CONNECTIVITY','general').strip() or 'unknown'
details = f'Tailscale: {local} · Phone {phone} · Desktop {desk}\nProton: {vpn}\n{via} · Internet: {internet}\nMetered: {meter}'
print(json.dumps({'text': f'TS {"●" if local=="online" else "○"} · VPN {vpn}', 'details':details}))
