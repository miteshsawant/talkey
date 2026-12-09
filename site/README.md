# talkey.cc

The landing page, a static site served by a Cloudflare Worker (static assets) on talkey.cc.
Design source: the Doop canvas "Talkey", frames "Landing v2 · On air" (desktop and mobile).

Preview locally:

    python3 -m http.server 4173 --directory site/public

Deploy (needs `npx wrangler login` once):

    cd site && npx wrangler deploy
