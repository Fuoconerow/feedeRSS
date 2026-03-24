# Nuove Funzionalità Export/Import

## Implementato con successo ✅

### Funzionalità Export

Quando premi "Esporta" nelle impostazioni, ora appare un dialogo con due opzioni:

1. **Solo fonti feed** 
   - Esporta un file CSV con gli URL delle fonti
   - Formato: nome;lingua;categoria;url
   - Utile per condividere solo la lista delle fonti

2. **Tutto (Backup completo)**
   - Esporta un file JSON con:
     - Tutte le fonti feed (con stato attivo/disattivo, preferiti, lingua, categorie, icona)
     - Impostazioni dell'app (lingua predefinita, altezza immagini, home di default)
     - Categorie personalizzate
     - Raggruppamenti Home (con icone e categorie associate)

### Funzionalità Import

Quando premi "Importa", ora puoi scegliere tra:

1. **Da file**
   - Seleziona un file CSV o JSON dal dispositivo
   - Riconosce automaticamente il formato:
     - Se inizia con `{` → JSON (backup completo)
     - Altrimenti → CSV (solo fonti)

2. **Da URL**
   - Inserisci l'URL di un file di backup
   - Scarica automaticamente e importa il contenuto
   - Supporta entrambi i formati (CSV e JSON)

### Import Automatico con Conferma

Il sistema rileva automaticamente il tipo di file e mostra una conferma appropriata:

**Importazione da CSV (solo fonti):**
- Mostra dialogo: "Le fonti feed verranno AGGIUNTE a quelle esistenti. Vuoi continuare?"
- Aggiunge le fonti senza sostituire quelle esistenti
- Se un feed esiste già (stesso URL), viene mantenuto quello esistente

**Importazione da JSON (backup completo):**
- Mostra warning con icona ⚠️:
  - "I settaggi verranno SOSTITUITI" (in arancione)
  - "Le fonti feed verranno AGGIUNTE" (in verde)
- Aggiunge le fonti (senza sostituire quelle esistenti)
- Sostituisce TUTTI i settaggi:
  - Lingua predefinita
  - Altezza immagini
  - Home di default
  - Categorie personalizzate (aggiunte, non rimosse)
  - Raggruppamenti Home (aggiornati completamente)

### Feedback Utente

- Messaggi di successo con dettagli (es. "Importate 15 fonti. 0 errori.")
- Messaggi di errore specifici in caso di problemi
- Notifiche durante il download da URL
- Dialoghi di conferma con icone visive (⚠️ per warning, ✓ per conferma)

### Format

**CSV (Solo fonti):**
```csv
nome;lingua;categoria;url
Corriere della Sera;it;notizie;https://www.corriere.it/rss/homepage.xml
```

**JSON (Backup completo):**
```json
{
  "version": "1.0",
  "exportDate": "2026-03-24T10:00:00.000Z",
  "settings": {
    "defaultLanguage": "it",
    "imageHeight": "medium",
    "defaultHomeGroupId": "g1",
    "customCategories": {"c123": "Architettura"},
    "feedGroups": [...]
  },
  "sources": [...]
}
```

## File Modificati

1. `lib/screens/settings_screen.dart`
   - Aggiunto dialog per scelta export
   - Aggiunto dialog per scelta import (file o URL)
   - Aggiunto metodi `_exportFeedsOnly`, `_exportEverything`
   - Aggiunto metodi `_importFromFile`, `_importFromUrl`, `_downloadAndImport`, `_processImportContent`
   - Aggiunto import per `package:http/http.dart`

2. `lib/providers/feed_provider.dart`
   - Aggiunto metodo `generateFullExport(SettingsProvider)` per esportare tutto in JSON
   - Aggiunto metodo `importFullExport(String, SettingsProvider)` per importare backup completo
   - Aggiunta classe `FullImportResult` per gestire il risultato dell'importazione
   - Aggiunto import per `settings_provider.dart`

## Note Tecniche

- L'importazione da JSON aggiorna le fonti esistenti se trovate (per URL)
- Le impostazioni vengono sovrascritte completamente
- Le categorie personalizzate vengono aggiunte (non rimosse)
- I raggruppamenti vengono aggiornati con quelli del backup
- Supporto per platform: Windows, macOS, Linux (salvataggio file diretto) e mobile (sharing)