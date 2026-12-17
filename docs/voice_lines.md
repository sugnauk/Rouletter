# Dealer voice lines

The game plays recorded dealer lines if they are present, and is silent without them (no
synthesised stand-in). Drop the files into `audio/voice/` as `.ogg` (preferred) or `.wav`, one
line per file, mono, 44.1 kHz, peaks around -3 dB, no long silence at either end. Options >
Dealer voice turns them off.

| File | Line | When |
|---|---|---|
| `no_more_bets` | "No more bets." | The ball is thrown (not on the shortest spins) |
| `n_0` ... `n_36` | "Zero", "One" ... "Thirty-six" | The ball lands; the dealer calls the number |
| `n_00` | "Double zero" | American wheel |
| `n_000` | "Triple zero" | If a wheel shows 000 |
| `red`, `black`, `green` | "Red." / "Black." / "Green." | Fallback when the number's line is missing |

The number file name is the pocket's label in lower case with spaces as underscores, so a
wheel with lettered or special pockets uses `n_<label>`. A short record of the casino murmur
underneath is fine; keep it consistent across lines.
