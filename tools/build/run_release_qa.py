#!/usr/bin/env python3
"""Build and exercise an isolated QA-only official release export.

This never changes or replaces the shipping executable. The two QA scripts and
one autoload registration exist only in the copied /tmp project and its export.
"""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
BASE = Path('/tmp/grand-thesis-auto-release-v1.0.0')
EVIDENCE = ROOT / 'artifacts/release_v1.0.0/qa'


def command(argv, env, log, cwd=None):
    log.parent.mkdir(parents=True, exist_ok=True)
    print('Running:', ' '.join(map(str, argv)), flush=True)
    with log.open('w') as stream:
        result = subprocess.run(list(map(str, argv)), cwd=cwd or ROOT, env=env,
                                stdout=stream, stderr=subprocess.STDOUT)
    output = log.read_text(errors='replace')
    if result.returncode or 'SCRIPT ERROR:' in output or 'Parse Error:' in output:
        raise RuntimeError(f'{log}: exit {result.returncode}\n{output[-5000:]}')


def main(args):
    stage = Path(args.stage).resolve()
    source = BASE / 'game'
    if not source.is_dir():
        raise RuntimeError(f'Build shipping export first: {source}')
    game = stage / 'game'
    if game.exists() and not args.reuse:
        raise RuntimeError(f'QA stage already exists: {game}; pass fresh --stage or --reuse')
    if not game.exists():
        shutil.copytree(source, game)
    qa = game / 'qa'
    qa.mkdir(exist_ok=True)
    for name in ['standalone_release_test.gd', 'standalone_inventory.gd']:
        shutil.copyfile(ROOT / 'tools/qa' / name, qa / name)
    project = game / 'project.godot'
    content = project.read_text()
    marker = 'CinematicDirector="*res://cinematics/cinematic_director.gd"\n'
    if content.count(marker) != 1:
        raise RuntimeError('Unexpected autoload section in QA copy')
    registration = 'ReleaseQA="*res://qa/standalone_release_test.gd"\n'
    if registration not in content:
        project.write_text(content.replace(marker, marker+registration))
    preset = game / 'export_presets.cfg'
    config = preset.read_text()
    shipping = str(ROOT / 'artifacts/release_v1.0.0/exports/linux/GrandThesisAuto.x86_64')
    qa_binary = EVIDENCE / 'GrandThesisAuto-QA.x86_64'
    if shipping in config:
        preset.write_text(config.replace(shipping, str(qa_binary)))
    elif str(qa_binary) not in config:
        raise RuntimeError('QA source presets do not identify the QA export')
    environment = os.environ.copy()
    for key, subdir in [('DATA','data'),('CONFIG','config'),('CACHE','cache')]:
        environment[f'XDG_{key}_HOME'] = str(stage / 'state' / subdir)
    engine = shutil.which('godot') or '/usr/local/bin/godot'
    command([engine,'--headless','--path',game,'--editor','--import'],environment,EVIDENCE/'qa_import.log')
    command([engine,'--headless','--path',game,'--export-release','Linux',qa_binary],environment,EVIDENCE/'qa_export.log')
    qa_binary.chmod(0o755)
    test_state = Path(args.state).resolve()
    if test_state.exists():
        raise RuntimeError(f'QA state already exists: {test_state}; pass fresh --state')
    test_state.mkdir(parents=True)
    for key, subdir in [('DATA','data'),('CONFIG','config'),('CACHE','cache')]:
        environment[f'XDG_{key}_HOME'] = str(test_state / subdir)
    environment['GTA_STANDALONE_QA_ROOT'] = str(test_state)
    user_args = ['--qa-output='+str(EVIDENCE/'standalone_report.json')]
    if args.capture:
        user_args.append('--qa-capture')
    command([qa_binary,*(['--headless'] if args.headless else []),'--',*user_args],
            environment,EVIDENCE/'qa_run.log',cwd=test_state)
    report = json.loads((EVIDENCE/'standalone_report.json').read_text())
    if report['failures']:
        raise RuntimeError(f'QA export failed {report["failures"]} checks')
    print(f'QA-only RELEASE export passed {report["checks"]} checks; shipping executable is separate.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--stage',default='/tmp/grand-thesis-auto-release-qa-v1.0.0')
    parser.add_argument('--state',default='/tmp/grand-thesis-auto-release-qa-state-v1.0.0')
    parser.add_argument('--headless',action='store_true')
    parser.add_argument('--capture',action='store_true')
    parser.add_argument('--reuse',action='store_true',help='Reimport and reexport an existing QA-only stage after changing QA scripts')
    try:
        main(parser.parse_args())
    except (OSError,ValueError,RuntimeError) as error:
        print(error,file=sys.stderr)
        sys.exit(1)
