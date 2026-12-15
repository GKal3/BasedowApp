<div align="center">

# Basedow App

**App mobile per la valutazione clinica dell'orbitopatia basedowiana**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-backend-3FCF8E?style=for-the-badge&logo=supabase&logoColor=white)
![ML Kit](https://img.shields.io/badge/ML%20Kit-face%20detection-4285F4?style=for-the-badge&logo=google&logoColor=white)
![OpenCV](https://img.shields.io/badge/OpenCV-opencv__dart-5C3EE8?style=for-the-badge&logo=opencv&logoColor=white)
![Status](https://img.shields.io/badge/stato-in%20sviluppo-FC8500?style=for-the-badge)

Progetto di tirocinio, **ancora in sviluppo**

</div>

---

## Indice

- [Descrizione](#descrizione)
- [Funzionalità](#funzionalità)
- [Flusso di una valutazione](#flusso-di-una-valutazione)
- [Modalità di acquisizione](#modalità-di-acquisizione)
- [Tecnologie](#tecnologie)
- [Avvio in locale](#avvio-in-locale)
- [Configurazione del backend](#configurazione-del-backend)
- [Struttura del progetto](#struttura-del-progetto)
- [Stato del progetto](#stato-del-progetto)

---

## Descrizione

L'orbitopatia basedowiana è una manifestazione oculare della malattia di Basedow-Graves. Per seguirne l'andamento il medico valuta nel tempo diversi segni clinici: arrossamento, gonfiore, retrazione palpebrale, dolore...

**Basedow App** accompagna il medico in questa valutazione: si fotografa il volto del paziente, si registrano i segni clinici di ciascun occhio e l'app calcola in automatico il **CAS** (*Clinical Activity Score*). Ogni paziente ha uno storico di valutazioni consultabile in qualsiasi momento, utile per confrontare l'evoluzione della malattia.

Ogni medico accede con il proprio account e vede solo i propri pazienti.

---

## Funzionalità

| | Funzionalità |
|---|---|
| Registrazione e accesso con email e password (Supabase Auth), con controllo dei requisiti della password |
| Gestione dei pazienti: creazione, modifica, eliminazione e ricerca per nome |
| Scheda paziente con dati anagrafici, note cliniche e storico delle valutazioni |
| Acquisizione guidata della foto del volto con fotocamera |
| Rilevamento automatico degli occhi (Google ML Kit) con ingrandimento di ciascun occhio |
| Valutazione di ogni occhio: iperemia e chemosi congiuntivale, edema della caruncola e della plica, iperemia ed edema palpebrale |
| Misura di MRD1 e MRD2 e calcolo dell'ampiezza della rima palpebrale |
| Sintomi riferiti dal paziente: dolore retrobulbare e dolore nei movimenti oculari |
| Calcolo automatico del CAS (su 7) per occhio destro e sinistro |
| Riepilogo finale con possibilità di modificare ogni sezione prima del salvataggio |
| Una sola valutazione al giorno per paziente, con conferma prima di sovrascrivere |
| Foto salvate su storage privato e mostrate tramite URL firmati a scadenza |

---

## Flusso di una valutazione

```
Foto  →  Occhio destro (OD)  →  Occhio sinistro (OS)  →  Sintomi  →  Riepilogo
```

1. **Foto**: scatto del volto con sagoma guida.
2. **Occhio destro e sinistro**: per ciascuno, gradazione 0–3 (assente, lieve, moderata, severa) dei segni congiuntivali e palpebrali, edema della caruncola (sì/no), MRD1 e MRD2 in millimetri.
3. **Sintomi**: dolore retrobulbare spontaneo e dolore nei movimenti oculari.
4. **Riepilogo**: CAS per entrambi gli occhi, tutti i valori inseriti e il pulsante di modifica per ogni sezione.

### Come viene calcolato il CAS

Per ciascun occhio si assegna un punto per ogni criterio presente, per un massimo di 7:

- iperemia congiuntivale (grado ≥ 1)
- chemosi congiuntivale (grado ≥ 1)
- iperemia palpebrale (grado ≥ 1)
- edema palpebrale (grado ≥ 1)
- edema della caruncola e della plica
- dolore retrobulbare spontaneo
- dolore nei movimenti oculari

I due sintomi dolorosi sono riferiti al paziente, quindi contano per entrambi gli occhi.

---

## Modalità di acquisizione

Dopo l'accesso si sceglie il modello di fotocamera da usare per le valutazioni.

| Modalità | Descrizione |
|---|---|
| **Fotocamera semplice** | Scatto senza guida in tempo reale. |
| **Fotocamera con guida live** | Sagoma sullo schermo e analisi dei fotogrammi in tempo reale: l'app controlla distanza, centratura, rotazione e inclinazione del viso e abilita lo scatto solo quando il paziente è ben posizionato. |
| **Fotocamera con rilevamento bollino** | Oltre alla guida, rileva un bollino verde di dimensioni note applicato sulla fronte per ricavare la scala della foto (mm per pixel). *In sviluppo.* |

### Come funziona

- **Guida in tempo reale**: ML Kit individua gli occhi su ogni fotogramma. Tutte le misure sono relative alla distanza tra gli occhi, quindi il comportamento è lo stesso su qualsiasi telefono e risoluzione.
- **Rilevamento degli occhi**: sulla foto scattata, ML Kit ricava i contorni degli occhi e l'app calcola un riquadro per ciascuno. La foto viene scartata se il volto non è frontale. I riquadri sono salvati come frazioni (0–1), quindi valgono a qualsiasi risoluzione.
- **Rilevamento del bollino**: con OpenCV si isola il verde nello spazio colore HSV, si cercano i contorni circolari e si verifica che il bollino sia uno solo, intero e di dimensione plausibile rispetto alla distanza tra gli occhi.

---

## Tecnologie

| Area | Tecnologie |
|---|---|
| Framework | Flutter, Dart |
| Stato | Riverpod |
| Navigazione | go_router (con redirect in base allo stato di login) |
| Backend | Supabase (Auth, PostgreSQL, Storage) |
| Fotocamera | camera |
| Visione artificiale | Google ML Kit (face detection), opencv_dart |
| Immagini | image |
| Interfaccia | Material 3, Google Fonts (Manrope) |
| Test | flutter_test |
| CI | GitHub Actions (build per il simulatore iOS) |

L'accesso ai dati passa da interfacce astratte (`AuthRepository`, `PatientRepository`): le schermate non dipendono da Supabase e il backend si può sostituire senza modificarle.

---

## Avvio in locale

### Requisiti

- Flutter con Dart ≥ 3.13.5
- Un progetto Supabase (vedi sezione successiva)
- Un dispositivo o simulatore Android / iOS. Il rilevamento del volto con ML Kit non è disponibile sul web.
- Per iOS: Xcode e CocoaPods (target minimo iOS 16.0)

### Installazione

```bash
git clone https://github.com/GKal3/BasedowApp.git
cd BasedowApp
flutter pub get
```

### Esecuzione

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project-id>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<publishable-key>
```

### Test

```bash
flutter test
```

---

## Configurazione del backend

Lo schema del database non è incluso nel repository. L'app si aspetta:

**Tabella `patients`**: `id`, `owner_id` (utente Supabase), `nome`, `cognome`, `data_nascita`, `note`, `created_at`.

**Tabella `evaluations`**: `id`, `patient_id` (con `on delete cascade`), `date`, `photo_path`, `eye_boxes_path`, `od` e `os` (jsonb con i dati clinici di ciascun occhio), `dolore_retrobulbare`, `dolore_movimenti_oculari`, `cas_od`, `cas_os`, `calibration` (jsonb).

**Bucket di Storage `photos`** (privato): le foto e i file JSON dei riquadri vengono salvati in `<owner_id>/<patient_id>/<evaluation_id>.jpg` e `.json`.

Poiché i dati riguardano pazienti, è opportuno attivare le **Row Level Security** su entrambe le tabelle e sul bucket, in modo che ogni medico possa accedere solo ai propri record.

---

## Struttura del progetto

```
lib/
├── main.dart, app.dart          # Avvio, inizializzazione Supabase, tema e router
├── data/                        # Repository (contratti, Supabase, in memoria) e provider
├── models/                      # Paziente, valutazione, occhio, riquadri, calibrazione
├── router/                      # Rotte e redirect
├── theme/                       # Palette colori e tema
├── shared/                      # Widget riusabili, formattatori, regole password
└── features/
    ├── auth/                    # Start, login, registrazione
    ├── patients/                # Elenco, scheda e form del paziente
    └── evaluation/              # Fotocamera, guida live, rilevatori, valutazione, riepilogo

test/                            # Test del calcolo del CAS e delle card di valutazione
.github/workflows/               # Build per il simulatore iOS
```

---

## Stato del progetto

Il progetto è sviluppato durante un tirocinio ed è **in fase di sviluppo**. Alcune parti sono ancora incomplete o da rifinire:
- il progetto non è ancora stato validato clinicamente.

> **Nota:** Basedow App è un prototipo a scopo di tirocinio