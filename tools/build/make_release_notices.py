#!/usr/bin/env python3
"""Generate private-release credit and rights notices from frozen manifests."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'tools/build/release_legal'


def manifest(name):
    return json.loads((ROOT / 'assets_source' / name).read_text())


def main():
    OUT.mkdir(exist_ok=True)
    assets = manifest('asset_manifest.json')['assets']
    credits = [
        'GRAND THESIS AUTO — CREDITI E LICENZE DEGLI ASSET (v1.0.0)',
        '',
        'Materiali PBR, modelli e illuminazione ambientale provengono dalle',
        'risorse CC0 qui elencate. Attribuzione volontaria; i creatori non',
        'patrocinano né approvano il gioco. Le versioni runtime possono essere',
        'ridimensionate, compresse o ottimizzate.',
        '',
    ]
    for asset in assets:
        if asset['license'] != 'CC0-1.0' or not asset['source_url'].startswith('https://'):
            raise ValueError(f'Asset without verified CC0/source: {asset["id"]}')
        creators = ', '.join(f'{name} ({role})' for name,role in asset['author'].items())
        credits += [f'{asset["role"]}: {asset["name"]} [{asset["provider"]}]',
                    f'  Creatori: {creators}',f'  Fonte: {asset["source_url"]}',
                    f'  Licenza: CC0 1.0 — {asset["license_url"]}','']
    credits += [
        'Godot Engine 4.7.2: licenza MIT e avvisi delle librerie/componenti',
        'integrati nei file GODOT_LICENSE.txt e GODOT_THIRD_PARTY_NOTICES.txt.',
        'I font di fallback sono incorporati nel motore e coperti dai relativi',
        'avvisi. Audio originale del progetto: effetti Missione 2 e rullo di',
        'tamburi; non sono dichiarati CC0. Fotografie, voce, illustrazioni e',
        'filmato dell’utente: consultare USO_PRIVATO.txt.',
    ]
    (OUT / 'ATTRIBUZIONI.txt').write_text('\n'.join(credits)+'\n')

    private = [
        'GRAND THESIS AUTO — AVVISO SUI CONTENUTI PERSONALI (v1.0.0)',
        '',
        'Questa copia è destinata alla distribuzione privata del gioco richiesta',
        'dall’utente. La presenza dei file nell’archivio non attribuisce al',
        'destinatario un diritto autonomo di pubblicarli, modificarli per altri',
        'usi o caricarli su servizi pubblici. Non si presume che i marchi, le',
        'persone ritratte e i contenuti dei filmati siano autorizzati per una',
        'distribuzione pubblica. Prima di pubblicare una release GitHub o',
        'ridistribuire pubblicamente, ottenere i permessi necessari.',
        '',
        'Contenuti forniti dall’utente inclusi nell’eseguibile:',
    ]
    paths = set()
    for name in ['splash_manifest.json','final_content_manifest.json']:
        for asset in manifest(name)['assets']:
            paths.add(asset['path'])
    for asset in manifest('audio/character_voice_manifest.json')['assets']:
        paths.add(asset['path'])
    for asset in manifest('finale_media_manifest.json')['files']:
        if asset['license'] == 'user-provided-private-use':
            paths.add(asset['path'])
    paths.add('game/assets/content/Sunset City Hero Montage.png')
    # Mission 2 portraits also carry user-provided private provenance.
    portraits = ROOT / 'game/assets/minigames/gang_recognition'
    for path in portraits.rglob('*') if portraits.exists() else []:
        if path.is_file() and path.suffix.lower() in {'.png','.jpg','.jpeg'}:
            paths.add(path.relative_to(ROOT).as_posix())
    for path in sorted(paths):
        if not (ROOT / path).is_file():
            raise FileNotFoundError(path)
        private.append('  '+path.removeprefix('game/'))
    private += ['', 'Gli originali personali restano fuori dal pacchetto quando',
                'esiste un derivato runtime. Nessun caricamento in rete è',
                'necessario per usare il gioco.']
    (OUT / 'USO_PRIVATO.txt').write_text('\n'.join(private)+'\n')
    print(f'Generated notices: {len(assets)} CC0 sources, {len(paths)} private runtime files.')


if __name__ == '__main__':
    main()
