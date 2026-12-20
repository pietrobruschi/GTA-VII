GRAND THESIS AUTO — GRADUATION EDITION v1.0.0
ISTRUZIONI PER LA VERSIONE AUTONOMA

INSTALLAZIONE E AVVIO
Estrai tutto l'archivio ZIP in una cartella a tua scelta. Mantieni insieme i file
della cartella estratta. Non serve installare Godot, Python, Blender o Git e non
serve una connessione Internet.

Windows 10/11 a 64 bit: avvia GrandThesisAuto.exe.
Linux a 64 bit: avvia GrandThesisAuto.x86_64 oppure Avvia.sh. Se il gestore
archivi non conserva il permesso di esecuzione, nel terminale della cartella
estratta esegui: chmod +x GrandThesisAuto.x86_64 Avvia.sh

I dati della partita e le impostazioni sono salvati nella cartella utente del
sistema operativo, separata dalla cartella del gioco. Non è richiesta la
scrittura nella cartella estratta.

COMANDI
WASD o frecce: camminare e guidare; Maiusc: correre a piedi.
E o Invio: interagire; Invio/Spazio: confermare nei menu.
Q/C: ruotare la telecamera a piedi; F: riportarla al centro.
Esc: pausa o ritorno al menu; R: rimettere l'auto in strada.
Tieni premuto Spazio per almeno 0,7 secondi per saltare una scena animata.
Domande e riconoscimento: frecce/WASD e Invio, tasti numerici o mouse.
Nella corsa finale: Spazio, freccia su, W o clic sinistro per saltare.

REQUISITI
PC x86_64 con istruzioni SSE4.2, Windows 10/11 o Linux desktop recente
(glibc 2.28 o successiva), 4 GB di RAM come base prudenziale, spazio libero
di almeno 1 GB per l'estrazione, audio e driver grafici funzionanti.
La resa predefinita usa Forward+ e richiede un driver Vulkan compatibile.
Scheda di riferimento: NVIDIA GeForce GTX 1650 Max-Q con 4 GB di VRAM;
8 GB di RAM sono consigliati. Queste sono indicazioni di compatibilità,
non una certificazione di prestazioni su tutti i PC.

SE IL GIOCO NON PARTE
1. Verifica di aver estratto l'intero ZIP e che lo SHA-256 corrisponda al file
   SHA256SUMS.txt fornito accanto all'archivio.
2. Aggiorna il driver grafico. Se Vulkan non è disponibile, usa
   Avvia_compatibilita.sh su Linux o Avvia_compatibilita.bat su Windows:
   selezionano OpenGL 3.3, senza cambiare la configurazione predefinita.
3. Su Linux verifica i permessi di esecuzione e che la cartella non sia montata
   con l'opzione «noexec». Puoi spostarla nella tua cartella utente.
4. Su Windows l'eseguibile non è firmato digitalmente: se appare un avviso di
   provenienza, controlla il nome del file e lo SHA-256 prima di procedere.
5. Se i salvataggi non funzionano, controlla che la tua cartella utente abbia
   spazio libero e permessi di scrittura. Conserva una copia dei salvataggi
   prima di reinstallare o ripristinare il sistema.

CONTENUTI E LICENZE
Le fotografie, le voci, il film finale e alcune illustrazioni sono contenuti
personali forniti per questo gioco privato. Non ripubblicarli senza il permesso
dei rispettivi titolari. Le licenze del motore e degli asset di terzi sono in
LICENZE/. La versione Windows è stata generata e controllata come archivio;
il collaudo nativo su Windows richiede ancora una macchina Windows.
