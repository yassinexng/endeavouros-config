"""Shell-only adapter for the existing EndeavourOS TUI deployer; dry by default."""
import argparse
import importlib.util
import os
import subprocess
import tarfile
import tempfile
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--installer', type=Path, default=Path.home() / 'GitHub/endeavouros-config')
    parser.add_argument('--ref', default='HEAD', help='trusted Inkit Git revision to deploy')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--dry-run', action='store_true')
    mode.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    if os.geteuid() == 0:
        parser.error('run as the desktop user')
    spec = importlib.util.spec_from_file_location('dots_setup', args.installer / 'tui/setup.py')
    setup = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(setup)
    root = Path(__file__).resolve().parent.parent
    target = Path(os.getenv('XDG_CONFIG_HOME') or Path.home() / '.config') / 'quickshell/inkit'
    if target.exists() or target.is_symlink():
        parser.error(f'{target} already exists; use a fresh profile')
    if args.apply and (not target.is_absolute() or target.parent.is_symlink()):
        parser.error('use an absolute, owner-controlled XDG config without a linked quickshell directory')
    ctx = setup.Ctx(dry_run=not args.apply, log=print)
    revision = subprocess.check_output(['git', '-C', root, 'rev-parse', '--verify', '--end-of-options', args.ref + '^{commit}'], text=True).strip()
    prefix = subprocess.check_output(['git', '-C', root, 'rev-parse', '--show-prefix'], text=True).strip()
    tree = revision + ':' + prefix.rstrip('/') if prefix else revision
    subprocess.run(['git', '-C', root, 'cat-file', '-e', revision + ':' + prefix + 'shell.qml'], check=True)
    if not args.apply:
        setup.deploy_dir(ctx, f'{root}@{revision}', target)
        return
    with tempfile.TemporaryDirectory() as temp:
        archive = Path(temp) / 'ink.tar'
        source = Path(temp) / 'inkit'
        checkout = subprocess.check_output(['git', '-C', root, 'rev-parse', '--show-toplevel'], text=True).strip()
        subprocess.run(['git', '-C', checkout, 'archive', '-o', archive, tree], check=True)
        with tarfile.open(archive) as files:
            files.extractall(source, filter='data')
        if not (source / 'shell.qml').is_file():
            parser.error('revision does not contain the Inkit shell')
        setup.deploy_dir(ctx, source, target)
        (target / '.inkit-deployment').write_text(revision + '\n')


if __name__ == '__main__':
    main()
