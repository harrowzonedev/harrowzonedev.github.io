# Harrow Zone for Quest

This folder is the game's website. GitHub shows it at `https://harrowzonedev.github.io/` and builds the Quest app (`harrow-zone.apk`) from it. The finished app is under **Releases**.

- The app is a shell around the website, which is how Meta packages web games. Keep the website up for as long as people play.
- To change the game, replace `index.html` and `sw.js`. Players get the new version by themselves.
- Never put the signing key in this folder. It belongs in the secret `SIGNING_KEY`.
- The fonts are under the SIL Open Font License (see `fonts`). The app shell in `android` is made with Meta's Bubblewrap, Apache License 2.0.
