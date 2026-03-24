# Sistema di Pre-caricamento Feed Swipe

## Problema Risolto ✅

**Problema originale:** Quando si faceva swipe tra le sezioni, durante la transizione (col dito a metà tra una sezione e l'altra) si vedevano le stesse notizie sia nella sezione di partenza che di destinazione. Solo dopo aver superato la metà dello swipe i contenuti venivano aggiornati.

**Soluzione implementata:** Sistema di cache intelligente con pre-caricamento delle pagine adiacenti.

## Come Funziona

### 1. Cache delle Pagine
- Ogni pagina (sezione) mantiene i suoi feed filtrati in cache
- Quando carichi una pagina, i suoi feed vengono salvati in memoria
- Cache cleared solo quando i feed vengono aggiornati dal server

### 2. Pre-caricamento Adiacenti
Quando visiti una pagina, il sistema pre-carica automaticamente:
- **Pagina a sinistra** (se esiste)
- **Pagina a destra** (se esiste)
- **Pagina dei preferiti** (se non già in cache)

### 3. Visualizzazione Durante Swipe
- Il PageView ora legge sempre dalla cache della pagina specifica
- Durante lo swipe intravedi già i feed corretti della destinazione
- Nessun ritardo o contenuti duplicati

## Implementazione Tecnica

### FeedProvider (`lib/providers/feed_provider.dart`)

**Nuove variabili:**
```dart
final Map<int, List<FeedItem>> _pageCache = {}; // Cache per pagina
```

**Nuovi metodi:**
- `getCachedItems(int page)` - Ottiene feed dalla cache
- `isPageCached(int page)` - Verifica se pagina è in cache
- `cachePage(int page, categories, onlyFavorites)` - Salva feed in cache
- `clearPageCache()` - Pulisce cache
- `preloadAdjacentPages(currentPage, allCategories, hasFavorites)` - Pre-carica pagine adiacenti
- `getItemsForPage(page, allCategories, hasFavorites)` - Ottiene feed (da cache o filtra)
- `_applyFiltersAndCache(cacheKey)` - Applica filtri e salva in cache

**Modificato:**
- `fetchFeeds()` - Ora chiama `clearPageCache()` quando aggiorna i feed

### HomeScreen (`lib/screens/home_screen.dart`)

**Modificato:**
- `_applyFilterForPage()` - Ora usa cache e pre-carica pagine adiacenti
- `PageView.builder` - Ora usa `getItemsForPage()` per ogni pagina invece di `provider.items`
- `onPageChanged` - Chiama `preloadAdjacentPages()` quando cambi pagina

## Prestazioni

### Vantaggi
✅ **Swipe fluido** - Nessun ritardo visivo durante la transizione
✅ **Contenuti corretti** - Vedi subito le notizie giuste mentre swipi
✅ **Cache intelligente** - Le pagine visitate rimangono in memoria
✅ **Pre-caricamento ottimizzato** - Solo pagine adiacenti, non tutte

### Considerazioni
⚠️ **Memoria** - La cache usa più memoria, ma rimane gestibile
⚠️ **Pre-caricamento asincrono** - Avviene in background senza bloccare UI
⚠️ **Cache cleared** - Solo quando refreshi i feed dal server

## Esempio di Utilizzo

### Scenario 1: Swipe da "Notizie" a "Tecnologia"
1. Sei su pagina 0 (Notizie) → Feed caricati e in cache
2. Sistemi pre-carica pagina 1 (Tecnologia) in background
3. Inizi swipe a destra → Vedi subito feed di Tecnologia
4. Completi swipe → Pagina 1 attiva con feed già pronti

### Scenario 2: Swipe veloce attraverso multiple pagine
1. Pagina 0 attiva → Pagine 0 e 1 in cache
2. Swipe a pagina 1 → Pagine 0, 1, 2 in cache
3. Swipe a pagina 2 → Pagine 1, 2, 3 in cache
4. ...ogni swipe pre-carica la prossima pagina

## Note Tecniche

- La cache usa il numero di pagina come chiave: `-1` (nessun filtro), `0-6` (gruppi), `7` (preferiti)
- Il pre-caricamento avviene solo se non già in cache
- La cache viene pulita solo quando `fetchFeeds()` viene chiamata
- Nessun impatto sulla funzionalità di ricerca o filtri manuali
- Compatibile con tutte le funzionalità esistenti (favorite, filtri, etc.)

## File Modificati

1. `lib/providers/feed_provider.dart` - Implementazione sistema cache
2. `lib/screens/home_screen.dart` - Integrazione con PageView

## Test Consigliati

1. **Swipe lento** - Verifica che i feed cambino gradualmente durante lo swipe
2. **Swipe veloce** - Verifica che le pagine siano già caricate
3. **Refresh feed** - Verifica che la cache venga pulita e ricaricata
4. **Preferiti** - Verifica che la pagina preferiti sia pre-caricata