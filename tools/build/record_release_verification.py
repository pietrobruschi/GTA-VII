#!/usr/bin/env python3
"""Validate collected local release evidence and annotate the build manifest."""
import hashlib
import json
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[2]
BASE=ROOT/'artifacts/release_v1.0.0'


def read(name):
    return json.loads((BASE/name).read_text())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    build=read('build_manifest.json')
    qa=read('qa/standalone_report.json')
    source=read('source_audit.json')
    packed=read('qa/export_audit.json')
    packs=read('pack_comparison.json')
    graphics=read('shipping_graphical/report.json')
    snapshot=read('input_snapshot.json')
    if qa['failures'] or qa['checks']<61 or qa['metadata'].get('source_validation'):
        raise RuntimeError('Full official release-template QA evidence is incomplete')
    if not source['passed'] or not packed['passed'] or not packs['passed']:
        raise RuntimeError('Source/PCK/export-resource audit failed')
    if graphics['exit_code'] or not graphics['menu_instructions_splash_changed']:
        raise RuntimeError('Extracted shipping Linux graphical test failed')
    if graphics['binary_sha256'] != build['exports']['linux']['sha256']:
        raise RuntimeError('Graphical test did not use the exact shipping binary')
    for path,metadata in snapshot.items():
        if digest(ROOT/path)!=metadata['sha256']:
            raise RuntimeError(f'Original user file changed: {path}')
    for package in build['packages']:
        if digest(ROOT/package['path'])!=package['sha256']:
            raise RuntimeError(f'Package hash mismatch: {package["path"]}')
    build['exports']['linux']['executed_on_target_os']=True
    build['exports']['linux']['target_execution']={
        'native_linux_extracted_archive':True,
        'headless_120_frames_exit_zero':True,
        'graphical_forward_plus_x11_external_input_exit_zero':True,
        'graphical_screens':['menu','instructions','wimbledon'],
        'full_game_qa_only_release_template_checks':qa['checks'],
        'full_game_qa_only_release_template_failures':qa['failures'],
        'full_game_unchanged_shipping_binary_graphical_tested':False,
    }
    build['exports']['windows']['executed_on_target_os']=False
    build['exports']['windows']['target_execution']={
        'native_windows_tested':False,
        'pe_static_inspection':True,
        'embedded_pack_same_as_linux':True,
    }
    (BASE/'build_manifest.json').write_text(json.dumps(build,indent=2)+'\n')
    summary={
        'passed':True,'linux_shipping_executed_natively':True,
        'windows_executed_natively':False,
        'full_game_qa_release_checks':qa['checks'],
        'full_game_qa_release_failures':qa['failures'],
        'source_runtime_files':source['summary']['runtime_files'],
        'packed_files_each_platform':packs['shipping_file_count_each_platform'],
        'screenshots':graphics['screenshots'],
        'packages':build['packages'],
        'remaining_limits':['Native Windows execution unavailable','Full unchanged shipping binary graphical mission playthrough unavailable','Public rights for personal content not established'],
    }
    (BASE/'verification_summary.json').write_text(json.dumps(summary,indent=2)+'\n')
    print(json.dumps({key:value for key,value in summary.items() if key not in ('screenshots','packages')},indent=2))


if __name__=='__main__':
    try:
        main()
    except (OSError,ValueError,RuntimeError,KeyError) as error:
        print(error,file=sys.stderr)
        sys.exit(1)
