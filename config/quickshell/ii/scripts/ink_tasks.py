"""Markdown checklist core adapted from ink-tasks for Quickshell."""
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import tempfile

os.umask(0o077)
HOME = Path.home() / 'Notes'
LISTS = HOME / 'Lists'
ACTIVE = HOME / '.ink-active'
TASK = re.compile(r'^(\s*(?:[-*+]|\d+[.)])\s+\[)([ xX])(\]\s+)(.*)$')


def tasks(text):
    fence = None
    section = ''
    for i, line in enumerate(text.splitlines()):
        code = re.match(r'^\s*(`{3,}|~{3,})', line)
        if code:
            if not fence:
                fence = code[1]
            elif code[1].startswith(fence):
                fence = None
        elif not fence and line.startswith('## '):
            section = line[3:].strip()
        elif not fence and (m := TASK.match(line)):
            yield dict(line=i, done=m[2] != ' ', content=m[4], section=section)
            section = ''


def replace(path, data, previous):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(data)
        tmp.flush()
        os.fsync(tmp.fileno())
    try:
        if read(path) != previous:
            raise ValueError('Note changed')
        os.replace(tmp.name, path)
    finally:
        Path(tmp.name).unlink(missing_ok=True)


def read(path):
    if path.is_symlink():
        raise ValueError('Expected regular file')
    return path.read_bytes() if path.exists() else b''


def update(action='list', name='', version='', index='0', title=''):
    choices = {'Today': HOME / 'today.md'}
    for path in sorted(LISTS.glob('*.md')):
        if path.is_file() and not path.is_symlink() and not path.name.startswith('.'):
            choices.setdefault(path.stem, path)
    active = read(ACTIVE)
    if action == 'create':
        name = name.strip()
        if not re.fullmatch(r"[\w][\w .&+'’()-]{0,47}", name):
            raise ValueError('Use a short name starting with a letter or number.')
        if name.casefold() in {key.casefold() for key in choices}:
            raise ValueError('That list already exists.')
        path = LISTS / (name + '.md')
        with path.open('x', encoding='utf8') as note:
            note.write(f'# {name}\n\n')
        choices[name] = path
        action = 'select'
    if action == 'list':
        name = active.decode().strip()
        if name not in choices:
            name = 'Today'
    path = choices[name]
    old = read(path)
    text = old.decode()
    undo = None
    if action == 'select':
        replace(ACTIVE, name.encode(), active)
    elif action != 'list':
        lines = text.splitlines(True)
        i = int(index)
        if action != 'add' and hashlib.sha256(old).hexdigest() != version:
            raise ValueError('Note changed')
        if action in ('add', 'edit') and (not title.strip() or len(title.splitlines(True)) != 1 or title != title.rstrip('\r\n')):
            raise ValueError('Expected one title')
        if action == 'add':
            eol = '\r\n' if '\r\n' in text else '\n'
            if text and not text.endswith('\n'):
                lines[-1] += eol
            lines.append('- [ ] ' + title + eol)
        elif action == 'undo' and TASK.fullmatch(title.rstrip('\r\n')):
            lines.insert(i, title)
        else:
            if not any(t['line'] == i for t in tasks(text)):
                raise ValueError('Task changed')
            line = lines[i]
            m = TASK.match(line.rstrip('\r\n'))
            if action == 'toggle':
                lines[i] = line[:m.start(2)] + ('x' if m[2] == ' ' else ' ') + line[m.end(2):]
            elif action == 'edit':
                lines[i] = line[:m.start(4)] + title + line[m.end(4):]
            elif action == 'remove':
                undo = dict(line=i, raw=lines.pop(i))
            else:
                raise ValueError('Invalid action')
        text = ''.join(lines)
        if action == 'add' and not any(t['line'] == len(lines)-1 for t in tasks(text)):
            raise ValueError('Close code block first')
        replace(path, text.encode(), old)
    return dict(name=name, lists=list(choices), path=str(path), source=text, tasks=list(tasks(text)),
                version=hashlib.sha256(text.encode()).hexdigest(), undo=undo)


if __name__ == '__main__':
    LISTS.mkdir(parents=True, exist_ok=True)
    with (HOME / '.ink.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        print(json.dumps(update(*sys.argv[1:])))
