"""Small fixes applied to the official web bundle at build time."""
import pathlib, sys
web = pathlib.Path(sys.argv[1])

def patch(old, new):
    hits = [p for p in web.glob('*.js') if old.encode() in p.read_bytes()]
    for p in hits:
        p.write_bytes(p.read_bytes().replace(old.encode(), new.encode()))
    print(f'{len(hits)} file: {old[:50]}' if hits else f'::warning::patch not applied: {old[:50]}')

# "#" in a file name is read as a URL fragment, so those relics returned 404
patch("await request(path,{cache:", "await request(path.replace(/#(?=\\d+\\.)/g,'%23'),{cache:")
patch("export const assetURL=path=>modAssetURL(path)||assetURLs.get(decodeURIComponent(path))||path;",
      "export const assetURL=path=>(modAssetURL(path)||assetURLs.get(decodeURIComponent(path))||path).replace(/#(?=\\d+\\.)/g,'%23');")
# log which duel-end step timed out
patch("' ms and was skipped')", "' ms and was skipped: '+step)")

# relic art is a local file: no in-memory blob copy (they failed to load after long sessions)
patch("||path.startsWith('assets/relics/')){const url", "){const url")
