# Elenco Modifiche TODO - feedeRSS

Ecco il riepilogo organico delle modifiche da implementare:

## 1. Organizzazione "Fonti Feed"
- **Raggruppamento per Sito:** I feed devono essere raggruppati automaticamente in base al dominio (es. tutti gli URL che contengono `www.tgcom24.it` sotto l'intestazione "tgcom24").
- **Controllo di Gruppo:** Possibilità di attivare/disattivare tutti i feed di un sito con un singolo click sull'intestazione del gruppo.

## 2. Gestione Eliminazione Fonti
- **Rimozione Long Press:** Eliminata l'azione di cancellazione tramite pressione prolungata.
- **Modalità Selezione:**
  - Inserimento pulsante "Cestino" nella barra superiore.
  - Al click, si attiva la selezione multipla.
  - Le fonti selezionate vengono evidenziate (es. sfondo rosso).
  - Pulsante in basso "Elimina selezionati" per confermare l'azione.

## 3. Home Screen: Barra Filtri Rapidi
- **Nuova Barra Superiore:** Posizionata sotto quella attuale (Titolo/Filtri/Settings).
- **Icone e Categorie:**
  - 📰 **Attualità** (Giornale)
  - ⚽ **Sport** (Pallone)
  - 🎭 **Intrattenimento** (Maschere)
  - 🎮 **Tech & Gaming** (Controller)
  - 🌿 **Lifestyle** (Foglia/Life)
  - 🎬 **Cultura & Formazione** (Pellicola)
  - 👥 **Community / Social** (Gruppo)
  - ⭐ **Preferiti** (Stella - sempre presente come 8° elemento)
- **Mappatura:** Le categorie devono essere fisse e tradotte per permettere il filtraggio corretto.

## 4. Sistema Categorie Gerarchico
Ogni fonte può appartenere a più (sotto)categorie:
1. **Attualità** (News, Politica, Economia, Cronaca, Esteri)
2. **Sport** (Calcio, Basket, Tennis, Motori, eSports)
3. **Intrattenimento** (Cinema, Serie TV, Musica, Gossip, Celebrità)
4. **Tech & Gaming** (Tecnologia, Startup, AI, Smartphone, Videogiochi)
5. **Lifestyle** (Cucina, Viaggi, Salute & Benessere, Fitness, Moda, Casa)
6. **Cultura & Formazione** (Libri, Arte, Storia, Scienza, Curiosità)
7. **Community / Social** (Trend, Meme, Viral, Opinioni, Creator)

## 5. Menu Contestuale Home (Long Press)
Sulla singola notizia, il long press deve mostrare:
- Aggiungi/Togli fonte dai preferiti
- Modifica fonte
- Deseleziona fonte (disattiva)
- Elimina fonte

## 6. Aggiunta Manuale Fonti
- In fase di aggiunta URL, deve essere richiesto obbligatoriamente (o opzionalmente) l'inserimento della categoria.
- Se vuota, viene assegnata a **MISC**.

## 7. Configurazione Filtri (Settings)
- Possibilità per l'utente di scegliere quali 7 macro-gruppi visualizzare nella barra dei filtri rapidi sulla Home (l'8° è sempre la Stella).

## 8. Altre Migliorie
- **Feed di Default:** Se la lista dei feed è vuota, l'app chiede se caricare un elenco di default da un CSV online.
- **Icone Fonti:** Tentativo di estrazione dell'icona della fonte (RSS image o favicon) per migliorarne il riconoscimento visivo.
- **Ottimizzazione Immagini Articoli:** Nella vista dettaglio, se l'immagine di copertina è presente, viene rimossa l'eventuale sua replica all'interno del corpo del testo per evitare doppioni.

## 9. Bug Fix & Ottimizzazioni (Post-Impl)
1. [ ] **Crash Filtri:** Risolvere crash quando si premono i filtri categoria (possibile mismatch id/dati).
2. [ ] **Filtro Singola Fonte:** Risolvere duplicati o assenza notizie quando si filtra per una sola fonte.
3. [ ] **Performance (De)selezione:** Ottimizzare attivazione/disattivazione massiva fonti (batch update) e ricalcolo immediato feed.
4. [ ] **Scroll to Top:** La lista deve tornare in cima al cambio filtro.
5. [ ] **Preferiti Esclusivi:** Il filtro "Preferiti" deve comportarsi come una categoria (mutuamente esclusivo).
6. [ ] **Layout Barra Filtri:** Adattare larghezza pulsanti filtri per occupare tutto lo schermo.
7. [ ] **Categoria in Creazione:** Richiedere la categoria anche durante l'aggiunta di una singola fonte.
