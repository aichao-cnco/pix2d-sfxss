# Publishing and releasing (pix2d-sfxss)

## First publish (an empty repository on GitHub already exists)

```sh
git config --global user.name  "YOUR NAME"
git config --global user.email "ID+aichao-cnco@users.noreply.github.com"   # the noreply address of the account (Settings > Emails)
cd pix2d-sfxss
git add -A && git commit -m "pix2d, pixscli, sfxss, sfxscli"
git branch -M main
git remote add origin https://github.com/aichao-cnco/pix2d-sfxss.git
git pull origin main --allow-unrelated-histories    # the repository was made with a LICENSE and a .gitignore: join the two histories
git push -u origin main
```

If `git pull` stops on `LICENSE` or `.gitignore`, keep the files of this folder: `git checkout --ours LICENSE .gitignore && git add LICENSE .gitignore && git commit`.

## A release

1. Put the version in the `CHANGELOG.md` of the project and in its source (`version()` of the tool).
2. Run the tests of the project (`sh pix2d/test.sh jexcmp` ...).
3. Build the tools: `jexcmp pixscli/tools/pixscli.jex -o pixscli` (and `-target x64` for Intel/AMD Linux, written `pixscli-x86_64`).
4. `git tag -a v0.2.0 -m "pix2d 0.2.0"` and `git push origin v0.2.0`.
5. `gh release create v0.2.0 pixscli pixscli-x86_64 --title "pix2d 0.2.0" --notes-file notes.txt` (the notes are the new lines of the CHANGELOG).
