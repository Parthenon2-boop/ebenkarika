# Ébenkarika

Rejtett árulós kártyajáték 4–7 főnek (Godot 4.7.2). Magyar, angol, német.
Windows, macOS, Android és böngésző; gép ellen, egy gépen többen, vagy online szobakóddal.

A Gyűrűk Ura hangulatát idézi, de saját világgal: saját nevek, helyek, rajzok, hangok és zene.

## Szabályok röviden

- 4–5 főnél 1, 6–7 főnél 2 Hollóköpenyes kém. A kémek ismerik egymást.
- Mindenkinek nyilvános szereplője van egy képességgel; az oldala titkos. Bodó, a gyűrűvivő mindig hű.
- Egy kör: a vezető csapatot választ → szavazás (elutasításnál a Szem lép) → a csapat titokban lapot tesz be
  (a kém árnyéklapot is) → felfordítás → **kör végi száműző szavazás**.
- A szövetség nyer, ha a karika eléri a Hamuhegyet (5. állomás), vagy minden kémet száműztek.
- A kémek nyernek, ha a Vörös Szem sávja megtelik, vagy a gyűrűvivőt száműzik.

## Fejlesztés

| Mappa | Mi van benne |
|---|---|
| `scripts/szabaly.gd` | a teljes szabály és a gépi játékos (felület nélkül) |
| `scripts/main.gd` | menük, asztal, animációk, egy gépen több ember, online szoba |
| `scripts/halo.gd` | online: Supabase Realtime broadcast; aláírt gazdaüzenetek, a titkok RSA + AES-CBC + HMAC védelemmel |
| `tools/hangok.py` | a hangok és a zene, programból (saját) |
| `tests/` | `teszt.gd` szabályteszt, `biztonsag.gd` online kulcsok és mentés, `felulet.gd` vissza gomb és újranyitás, `egyensuly.gd` gépi meccsek, `jelzo.gd` helyi próbaszerver |

```
godot --headless --path . -s res://tests/teszt.gd
godot --headless --path . -s res://tests/egyensuly.gd
godot --headless --path . -s res://tests/biztonsag.gd
godot --headless --path . -s res://tests/felulet.gd
godot --path . -- --proba-helyi
godot --path . --write-movie oktato.avi --fixed-fps 30 --resolution 1280x720 -- --oktato=hu   # oktatóvideó (hu/en/de)
```

`tools/racs_vago.py`: a ChatGPT-ből letöltött rácsos képek (2×2, 3×2) szétvágása az `art/` mappába;
az eredetik az `art_forras/` mappában vannak (gitben nem).

Online szoba: a csatorna neve `tv-eb-<KÓD>`, így a Parthenon-játékok meglévő `tv-` szobaszabálya alá esik
(bejelentkezett Parthenon-fiók kell). A szobakód a gazda RSA-kulcsának lenyomata; a gazda minden üzenetét
aláírja. A vendég azonosítója egy csak nála lévő szobatitok lenyomata (`user://halo_titok.bin`-ből), így más
nem jegyezheti be a kulcsát a helyére, de a visszatérő játékos igen. Az online játszmát a gazda is menti:
összeomlás után a „Folytatás” ugyanazt a szobát (ugyanazzal a kóddal) nyitja újra. Helyi próba: `jelzo.gd`,
aztán `--proba-gazda=x` és `--proba-vendeg=x` (`--jelzo=ws://127.0.0.1:27031/`; a kódot a gazda a
`user://proba_kod.txt`-be írja).

Kiadás: `git tag vX.Y && git push origin vX.Y` – a GitHub Actions elkészíti a Windows, macOS, web
(és ha megvannak a tároló titkai, Android) csomagot.

Betűk: Cinzel és EB Garamond (SIL Open Font License, `fonts/OFL-*.txt`).
