# QuotaBar

Quanta quota settimanale hai già usato? QuotaBar mostra **Claude Code** e **Codex** nella barra dei menu di macOS. Un clic apre le percentuali per sessione e settimana, il tempo al prossimo reset e i crediti Codex disponibili.

![Barra dei menu con le due percentuali](docs/menu.png)

![Pannello di QuotaBar con dati di esempio](docs/panel.png)

*Anteprima con dati fittizi. L’interfaccia è in italiano.*

## Installazione

Serve un Mac con macOS 14 o successivo, i Command Line Tools di Apple con Swift e Python 3 in `/usr/bin/python3`. Testato su Apple Silicon con macOS 27. Se mancano gli strumenti di sviluppo, esegui `xcode-select --install` e attendi il completamento.

Configura i servizi che vuoi usare. Se uno manca, l'altro continua ad aggiornarsi.

- **Codex** richiede la [CLI di Codex](https://github.com/openai/codex) con accesso effettuato e un account che espone i limiti di utilizzo.
- **Claude Code** richiede [Claude Code](https://code.claude.com/docs/en/overview) con accesso effettuato, Node.js e [ccstatusline](https://github.com/sirmalloc/ccstatusline). La versione provata è installabile con `npm install -g ccstatusline@2.2.34`. QuotaBar riconosce anche quella versione nella cache locale di npx.

Compila e apri l’app dal Terminale.

```sh
git clone https://github.com/mdrzn/QuotaBar.git
cd QuotaBar
./build.sh
open build/QuotaBar.app
```

Per tenerla nella cartella Applicazioni personale, esci da QuotaBar e sposta `build/QuotaBar.app` in `~/Applications`. Aprila dalla nuova posizione e attiva **Apri al login** se vuoi avviarla automaticamente. La compilazione usa una firma locale ad hoc.

## Come leggere i dati

- A sinistra trovi Claude Code, a destra Codex. Le cifre indicano la **percentuale consumata**. Le icone cambiano colore al 75% e al 90%.
- QuotaBar aggiorna i dati ogni tre minuti, al risveglio del Mac e quando premi la freccia circolare. I tempi di reset seguono il fuso orario del Mac.
- Un punto dopo la percentuale segnala una lettura fallita o dati vecchi di oltre 15 minuti. Il trattino indica una quota assente o una finestra scaduta.
- Le finestre disponibili dipendono dal piano. Se più file della cache di Claude corrispondono alla stessa percentuale, viene mostrato solo il dato settimanale.
- Le frecce accanto ai servizi aprono le rispettive pagine di utilizzo.

## Dati e dipendenze

L’interfaccia SwiftUI e AppKit avvia un piccolo lettore Python che usa solo la libreria standard. Codex espone i limiti tramite `account/rateLimits/read` su stdio. Per Claude il lettore esegue ccstatusline con una configurazione separata, legge la sua cache locale e interroga `claude auth status --json` per il piano.

Le CLI possono contattare i rispettivi servizi con le autorizzazioni già presenti sul Mac. QuotaBar non richiede una chiave API aggiuntiva, permessi di Accessibilità o registrazione dello schermo. Non include telemetria propria. Le interfacce delle CLI e la struttura della cache possono cambiare.

Se un servizio resta vuoto, controlla che i suoi comandi siano disponibili in `~/.local/bin`, `/opt/homebrew/bin` o `/usr/local/bin`. Le applicazioni avviate dal Finder non caricano necessariamente la configurazione della shell.

## Sviluppo

I test usano dati sintetici e non richiedono account. Dopo la build, la modalità di anteprima rigenera le immagini in `docs/` con numeri di esempio.

```sh
/usr/bin/python3 -m unittest discover -s tests -v
./build.sh
build/QuotaBar.app/Contents/MacOS/QuotaBar --preview
```

Per segnalare un problema, indica la versione di macOS e delle CLI coinvolte. Evita di allegare credenziali, cache o schermate di account personali.

## Licenza

[GNU Affero General Public License v3.0 only](LICENSE) · SPDX `AGPL-3.0-only`

Progetto indipendente, senza affiliazione con OpenAI o Anthropic.
