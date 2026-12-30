# Logistic Wi-Fi

Mod do Factoria 2.1, který dělí překrývající se pole roboportů na samostatné logistické sítě. Velikost: M.

Doména: factorio-mod – obecná pravidla domény jsou ve skillu, tady se neopakují.

## Spuštění a ověření

- Propojit do hry: `bash tools/link-mod.sh`
- Sestavit zip: `bash tools/package.sh`
- Automatické testy zatím nejsou (šablony ve skillu `factorio-mod`).

## Mapa projektu

- `logistic-wifi/control.lua` – převzatá runtime logika: přepínání kanálů, synchronizace bonusů, události
- `logistic-wifi/control/` – `channels` (jména forces), `guis` (okna), `badges` (čísla kanálů nad entitami)
- `logistic-wifi/data.lua`, `settings.lua` – výzkum, nástroj na přepínání, nastavení
- `docs/workflow.md` – cílové chování z pohledu hráče; při změně chování ho aktualizovat

## Rozhodnutí a pravidla tohoto projektu

- Síť = skrytá spřátelená force `<force>.channel.<N>`; kanál 0 = force hráče. Formát jména neměnit, jsou na něm
  závislé uložené hry. Roboty řídí engine, žádná logika nad roboty v každém ticku.
- Prototypy a nastavení si drží původní jména (`logistic-channel*`, `logiNetChannel*`), aby fungovalo převzetí savů
  z `LogiNetChannels` a `loginetchannels-21` (`migrates_from` + `on_init`).
- `logistic-wifi` je pracovní interní jméno; po publikaci už změnit nejde.
- Zachovat MIT licenci a uvedení autorů ceresward a enragedbaldrick.
- Převzatý kód má anglické komentáře; nový a přepisovaný kód komentovat česky.

Stav práce: viz `STATUS.md`.
