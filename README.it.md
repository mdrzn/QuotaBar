# <a href="https://github.com/mdrzn/QuotaBar/releases"><img align="right" height="20" src="https://img.shields.io/github/downloads/mdrzn/QuotaBar/total?color=2ea44f" alt="Download delle release"></a> <a href="README.it.md" title="Italiano"><img align="right" width="22" height="22" src="https://github.githubassets.com/images/icons/emoji/unicode/1f1ee-1f1f9.png?v8" alt="IT"></a><a href="README.md" title="English"><img align="right" width="22" height="22" src="https://github.githubassets.com/images/icons/emoji/unicode/1f1ec-1f1e7.png?v8" alt="EN"></a>&nbsp; QuotaBar

Quanta quota settimanale hai già usato? QuotaBar mostra **Claude Code** e **Codex** nella barra dei menu di macOS. Un clic apre le percentuali per sessione e settimana, il tempo al prossimo reset e i crediti Codex disponibili.

**[Scarica QuotaBar 1.2.0 per Mac](https://github.com/mdrzn/QuotaBar/releases/download/v1.2.0/QuotaBar-1.2.0-macOS-universal.pkg)** · macOS 14 o successivo · Apple Silicon e Intel

![Barra dei menu con le due percentuali](docs/menu.png)

![Pannello di QuotaBar con dati di esempio](docs/panel.png)

*Anteprima con dati fittizi. L’interfaccia è in italiano.*

## Installazione

1. Scarica il file **.pkg** dal link sopra. Se QuotaBar è già aperta, scegli **Esci** dal suo pannello.
2. Fai doppio clic sul file e segui la procedura di installazione. Il Mac può chiedere la password di un amministratore.
3. Apri **Applicazioni → QuotaBar**. L’app compare nella barra dei menu vicino all’orologio. Puoi attivare **Apri al login** dal pannello.

### Se macOS blocca l’installazione

Il pacchetto non è firmato con Developer ID né notarizzato da Apple. Se macOS indica che non può verificare lo sviluppatore o la sicurezza del pacchetto, procedi solo se hai scaricato il file dalla [release ufficiale di QuotaBar](https://github.com/mdrzn/QuotaBar/releases/latest) e ti fidi della sua provenienza.

1. Dopo il doppio clic sul file `.pkg`, chiudi l’avviso senza spostare il file nel Cestino.
2. Apri il menu **Apple () → Impostazioni di Sistema → Privacy e sicurezza**.
3. Scorri fino alla sezione **Sicurezza**. Cerca il messaggio relativo a QuotaBar e fai clic su **Apri comunque**.
4. Se richiesto, usa Touch ID o inserisci la password del Mac. Conferma con **Apri** o **Apri comunque**.
5. Segui le istruzioni dell’installer. Al termine apri **Applicazioni → QuotaBar**.

**Non trovi “Apri comunque”?** Fai di nuovo doppio clic sul file `.pkg` e torna subito in **Privacy e sicurezza**. Su un Mac aziendale l’opzione potrebbe essere disabilitata. In quel caso contatta il reparto IT.

Se macOS segnala che il file è danneggiato o contiene software dannoso, interrompi l’installazione. [Guida Apple sulla sicurezza delle app](https://support.apple.com/it-it/102445)

### Servizi necessari

L’installer include QuotaBar. Non servono Python, Xcode o compilazione. Le applicazioni da monitorare vanno configurate separatamente. Le sole app web non bastano.

Configura i servizi che vuoi usare. Se uno manca, l'altro continua ad aggiornarsi.

- **Codex** richiede la [CLI di Codex](https://github.com/openai/codex) con accesso effettuato e un account che espone i limiti di utilizzo.
- **Claude Code** richiede [Claude Code](https://code.claude.com/docs/en/overview) con accesso effettuato, Node.js e [ccstatusline](https://github.com/sirmalloc/ccstatusline). La versione provata è installabile con `npm install -g ccstatusline@2.2.34`. QuotaBar riconosce anche quella versione nella cache locale di npx.

### Compilazione facoltativa

Per compilare dai sorgenti servono gli strumenti di sviluppo Apple con Swift. La build crea una app universale con firma locale ad hoc.

```sh
git clone https://github.com/mdrzn/QuotaBar.git
cd QuotaBar
./build.sh
open build/QuotaBar.app
```

Per tenerla nella cartella Applicazioni personale, esci da QuotaBar e sposta `build/QuotaBar.app` in `~/Applications`. Aprila dalla nuova posizione e attiva **Apri al login** se vuoi avviarla automaticamente. La compilazione usa una firma locale ad hoc.

## Aggiornamenti

QuotaBar 1.2.0 può riavviarsi per applicare un aggiornamento verificato dopo 30 secondi senza input, con il pannello chiuso e la lettura delle quote terminata. Disattiva il riavvio in **Aggiornamenti** per installare alla chiusura oppure disattiva il download automatico per scegliere quando scaricare. Sparkle verifica le firme del feed e dello ZIP.

La prima compilazione scarica Sparkle e ne verifica il checksum. Per pubblicare una release, salva la nuova `VERSION` in un commit ed esegui `./prepare-release.sh` con la chiave originale nel Portachiavi (`io.github.mdrzn.QuotaBar`). Pubblica insieme i quattro file di `dist/vX.Y.Z` nella release stabile `vX.Y.Z` su GitHub. Conserva una copia privata della chiave fuori dal repository.

## Come leggere i dati

- A sinistra trovi Claude Code, a destra Codex. Le cifre indicano la **percentuale consumata**. Le icone cambiano colore al 75% e al 90%.
- QuotaBar aggiorna i dati ogni tre minuti, al risveglio del Mac e quando premi la freccia circolare. I tempi di reset seguono il fuso orario del Mac.
- Un punto dopo la percentuale segnala una lettura fallita o dati vecchi di oltre 15 minuti. Il trattino indica una quota assente o una finestra scaduta.
- Le finestre disponibili dipendono dal piano. Se più file della cache di Claude corrispondono alla stessa percentuale, viene mostrato solo il dato settimanale.
- Le frecce accanto ai servizi aprono le rispettive pagine di utilizzo.

## Dati e dipendenze

Il lettore delle quote e l’interfaccia sono scritti in Swift. Codex espone i limiti tramite `account/rateLimits/read` su stdio. Per Claude il lettore esegue ccstatusline con una configurazione separata, legge la sua cache locale e interroga `claude auth status --json` per il piano.

Le CLI possono contattare i rispettivi servizi con le autorizzazioni già presenti sul Mac. QuotaBar non richiede una chiave API aggiuntiva, permessi di Accessibilità o registrazione dello schermo. Non include telemetria propria. Le interfacce delle CLI e la struttura della cache possono cambiare.

Se un servizio resta vuoto, controlla che i suoi comandi siano disponibili in `~/.local/bin`, `/opt/homebrew/bin` o `/usr/local/bin`. Le applicazioni avviate dal Finder non caricano necessariamente la configurazione della shell.

## Sviluppo

I test usano dati sintetici e non richiedono account. Dopo la build, la modalità di anteprima rigenera le immagini in `docs/` con numeri di esempio.

```sh
./release.sh  # compila, esegue i test e verifica il pacchetto
build/QuotaBar.app/Contents/MacOS/QuotaBar --preview
```

Per segnalare un problema, indica la versione di macOS e delle CLI coinvolte. Evita di allegare credenziali, cache o schermate di account personali.

## Licenza

[GNU Affero General Public License v3.0 only](LICENSE) · SPDX `AGPL-3.0-only`

Progetto indipendente, senza affiliazione con OpenAI o Anthropic.
