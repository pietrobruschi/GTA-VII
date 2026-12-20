#!/usr/bin/env python3
"""Compare a running QA release's packed-resource probes to the source audit."""
import argparse
import json
from pathlib import Path
import sys

from audit_distribution import compare_export


def main(args):
    source = json.loads(Path(args.source).read_text())
    packed = json.loads(Path(args.packed).read_text())
    exported = {
        'files': [entry['path'] for entry in packed['files']],
        'resources': [
            {'path': entry['path'], 'exists': entry['exists'],
             'loaded': entry.get('loaded'), 'sha256': entry.get('sha256')}
            for entry in packed['logical_resources']
        ],
    }
    result = compare_export(source['runtime_inventory'], exported, require_load_proof=True)
    result['packed_file_count'] = len(exported['files'])
    result['packed_probe_problems'] = packed['problems']
    result['passed'] = result['passed'] and not packed['problems']
    Path(args.output).write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps({key: value for key, value in result.items() if not isinstance(value, list)}, indent=2))
    if not result['passed']:
        for key in ['missing','failed_load','hash_mismatch','representation_without_load_proof','development_files_present','packed_probe_problems']:
            if result.get(key):
                print(key, result[key][:15], file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source',default='artifacts/release_v1.0.0/source_audit.json')
    parser.add_argument('--packed',default='artifacts/release_v1.0.0/qa/packed_inventory.json')
    parser.add_argument('--output',default='artifacts/release_v1.0.0/qa/export_audit.json')
    main(parser.parse_args())
