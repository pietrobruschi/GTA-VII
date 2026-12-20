#!/usr/bin/env python3
"""Verify shipping Windows/Linux embedded PCKs and QA export equivalence."""
import json
from pathlib import Path
import sys

BASE = Path('artifacts/release_v1.0.0')


def files(path):
    report = json.loads(path.read_text())
    if not report['mounted'] or report['errors']:
        raise RuntimeError(f'Embedded pack did not mount cleanly: {path}')
    entries = {item['path']: item for item in report['files']}
    if len(entries) != report['count'] or not all(item.get('exists') and item.get('sha256') for item in entries.values()):
        raise RuntimeError(f'Incomplete packed file list: {path}')
    return entries


def main():
    linux = files(BASE / 'shipping_linux_pack.json')
    windows = files(BASE / 'shipping_windows_pack.json')
    if linux != windows:
        raise RuntimeError('Shipping Windows and Linux PCK contents differ')
    qa = json.loads((BASE / 'qa/packed_inventory.json').read_text())
    qa_files = {item['path']: item for item in qa['files']}
    expected_qa_only = {
        'res://qa/standalone_inventory.gd.remap',
        'res://qa/standalone_inventory.gdc',
        'res://qa/standalone_release_test.gd.remap',
        'res://qa/standalone_release_test.gdc',
    }
    differences = sorted(path for path in linux if linux[path]['sha256'] != qa_files.get(path,{}).get('sha256'))
    qa_only = set(qa_files) - set(linux)
    if differences != ['res://.godot/uid_cache.bin','res://project.binary'] or qa_only != expected_qa_only or set(linux)-set(qa_files):
        raise RuntimeError(f'QA export differs beyond its autoload and UID cache: {differences}; QA-only: {sorted(qa_only)}')
    result = {
        'passed': True,
        'shipping_file_count_each_platform': len(linux),
        'shipping_windows_linux_pack_files_byte_identical': True,
        'qa_common_files_byte_identical': len(linux)-len(differences),
        'qa_only_files': sorted(qa_only),
        'qa_modified_files': differences,
        'shipping_qa_scripts_absent': not any(path.startswith('res://qa/') for path in linux),
    }
    (BASE / 'pack_comparison.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))


if __name__ == '__main__':
    try:
        main()
    except (OSError,ValueError,RuntimeError,KeyError) as error:
        print(error,file=sys.stderr)
        sys.exit(1)
