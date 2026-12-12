# talkey.cc

The landing page, a static site served by a Cloudflare Worker (static assets) on talkey.cc.
Design source: the Doop canvas "Talkey", page "Landing v4 · Night": frames "Landing v4 · Night, desktop" (HLFXVZpe38), mobile (AcVxkpAunD) and the interaction states (MXxzjoWKst).

Preview locally:

    python3 -m http.server 4173 --directory site/public

Deploy (needs `npx wrangler login` once):

    cd site && npx wrangler deploy
