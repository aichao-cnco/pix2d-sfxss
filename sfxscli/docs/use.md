# Use

For: someone who makes sound files from songs. Assumes: the engine `sfxss` next to this folder (its song format is in `../sfxss/docs/TRK.md`).

| command | what it does |
|---|---|
| `sfxscli render SONG.trk -o OUT.wav` | plays the song into a mono 16-bit WAV file at the rate of the song; the file ends when the last note has faded (at most 5 seconds after the last row) |
| `sfxscli info FILE` | tells what is in a song (`.trk`: title, rate, tempo, channels, rows, length) or in a WAV file (`.wav`: format, rate, samples, length) |
| `sfxscli help [COMMAND]` | the page of a command, or every page |
| `sfxscli --help`, `-h` | one screen of help |
| `sfxscli --version`, `-V` | the version |
| `sfxscli --words` | the words of the tool, for completion (the first line is `# sfxscli VERSION`) |

**Exit codes:** 0 ok; 1 an error of the work (a file that cannot be read, a song with a mistake, an output that cannot be written); 2 wrong words (the message shows the line, `^^^^` under the wrong word, the near word and the valid words).

**Not yet:** `play` (needs a sound sink), `--json`, completion scripts, other formats than WAV, a volume flag.
