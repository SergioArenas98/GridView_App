# Proof: Jolpica-first base import on staging R2 and production P0 (local only)

Branch `feat/jolpica-sourced-content` (dataset `2026.12.20.2`, ADR 0033
amendment A1). Nothing was imported, activated, deployed or published. The
custody exports of the active revisions were read locally: staging R2
(`9d82a6e1…`, seq 3, export `sha256:4706cbdf…`) and production P0 (`75c87f54…`,
seq 1, export `sha256:313228fd…`).

## Method

1. `scripts/identity/curated-base-import.mjs` built each environment's
   `import-base` request from the published files at the branch commit and
   applied it to the parent export with the Worker's own `applyReviewedBase`,
   label rule, `verifyRevisionExport` and `verifyCatalogFile`. The child
   revisions (staging seq 4, production seq 2) are local test revisions only.
2. `season-batch` generation from the complete frozen capture of 2026-12-20
   (rounds 1-23, 53 requests, all HTTP 200; `capture.json` `sha256:7fb5e321…`)
   and, for production strict, the capture of 2026-10-19. Every run used
   `--identity-mode runtime` and the environment's catalog export:
   - **baseline:** `d411a7ad` (master before #140, the step 5 proof baseline)
     with the parent export (the baseline checkout only had its 2 MiB export
     read cap raised);
   - **deploy:** this branch with the parent export, which is what scheduled
     runs see between the deploy and the activation;
   - **final:** this branch with the child export.
3. Every differing leaf between deploy (byte-identical to baseline) and final
   was classified. A leaf counts as classified only when its new value equals
   the published value for that exact entity and field, or is a zone, date,
   display name, circuit name of the event's circuit, content label or catalog
   pin of the expected form. Everything else is reported unclassified.

## Results

| Check                                           | Staging (R2)                                                                                                  | Production (P0)                       |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------- | ------------------------------------- |
| Request bytes (limit 2,097,152)                 | 646,213                                                                                                       | 646,213                               |
| Payload (`baseArtifact`, `baseArtifactHash`)    | identical in both; the hash depends on the source commit, so the builder recomputes it from the merged commit | same                                  |
| Child lineage bytes (limit 2,097,152)           | 2,007,164                                                                                                     | 1,660,610                             |
| Lineage room left after the import              | 89,988                                                                                                        | 436,542                               |
| Child export file bytes (generator bound 4 MiB) | 2,926,968                                                                                                     | 2,259,470                             |
| Child `baseContentDigest` = deployed bundle     | yes (`sha256:5625915e…`)                                                                                      | yes                                   |
| Drivers / bindings                              | 34 / 95, targets unchanged                                                                                    | 34 / 95, targets unchanged            |
| Zones / round 16                                | 24 / "Bahrain Grand Prix in Malaysia"                                                                         | 24 / "Bahrain Grand Prix in Malaysia" |
| Season projection hash                          | `sha256:a997b622…`                                                                                            | same                                  |

After the import, staging and production publish identical documents. Staging
keeps 89,988 bytes of lineage room after this import: enough for reviewed
corrections, not for a second base import of this size.

The catalog labels a changed season projection with the decision date
(`<yyyy.mm.dd>.1`), and the published `contentVersion` carries that label. The
rehearsal decided on 2026-12-20, hence `2026.12.20.1` in the runs below; the
real imports will carry their own date. The content files' `datasetVersion`
(`2026.12.20.2`) selects the catalog corpus profile C2.

| Run                          | Capture    | Baseline vs deploy  | Deploy vs final              |
| ---------------------------- | ---------- | ------------------- | ---------------------------- |
| staging, optional drivers    | 2026-12-20 | byte-identical      | 1,639 leaves, 0 unclassified |
| production, optional drivers | 2026-12-20 | byte-identical      | 1,639 leaves, 0 unclassified |
| production, strict           | 2026-10-19 | (baseline vs final) | 1,614 leaves, 0 unclassified |

`raceStartTime` changed in 0 leaves.

### Vandoorne and the strict inventory

Jolpica's 2026 driver list now also holds `vandoorne` (no 2026 race entry, no
GridView identity). Under `optional-driver-inventory-v1`, the policy both
environments run, he is ignored: no output of any run mentions him, and the
deploy runs stay byte-identical to the baseline. Under `strict-v1` every run on
the 2026-12-20 capture is withheld (`resource-unavailable`), with or without
this branch, and also with `vandoorne` removed from a local copy of the capture;
the baseline code is equally withheld on the 2026-11-23 capture. Strict is
therefore unrelated to this change and to Vandoorne; the strict proof uses the
2026-10-19 capture, as before.

### Leaves by category

| Category                                                   | staging 12-20 | production 12-20 | production 10-19 strict |
| ---------------------------------------------------------- | ------------: | ---------------: | ----------------------: |
| catalog pin: baseContentDigest                             |             1 |                1 |                       1 |
| catalog pin: catalogHash                                   |             1 |                1 |                       1 |
| catalog pin: datasetVersion                                |             1 |                1 |                       1 |
| catalog pin: exportSha256                                  |             1 |                1 |                       1 |
| catalog pin: revisionId                                    |             1 |                1 |                       1 |
| catalog pin: seasonProjectionHash                          |             1 |                1 |                       1 |
| curation: circuit.cornerCount (unverified value removed)   |            12 |               12 |                      12 |
| curation: circuit.country                                  |            38 |               38 |                      38 |
| curation: circuit.countryCode                              |            70 |               70 |                      70 |
| curation: circuit.direction (unverified value removed)     |            12 |               12 |                      12 |
| curation: circuit.firstGrandPrixYear                       |            36 |               36 |                      36 |
| curation: circuit.lapRecord                                |            52 |               52 |                      52 |
| curation: circuit.latitude                                 |            38 |               38 |                      38 |
| curation: circuit.lengthMeters                             |            36 |               36 |                      36 |
| curation: circuit.locality                                 |            74 |               74 |                      74 |
| curation: circuit.longitude                                |            44 |               44 |                      44 |
| curation: circuit.name                                     |            20 |               20 |                      20 |
| curation: constructor.biography (unverified value removed) |             2 |                2 |                       2 |
| curation: constructor.colorPrimary                         |            57 |               57 |                      55 |
| curation: constructor.countryCode                          |            12 |               12 |                      12 |
| curation: constructor.name                                 |            27 |               27 |                      25 |
| curation: constructor.nationality                          |            12 |               12 |                      12 |
| curation: constructor.shortName                            |            33 |               33 |                      31 |
| curation: driver.countryCode                               |            94 |               94 |                      88 |
| curation: driver.dateOfBirth                               |            52 |               52 |                      50 |
| curation: driver.familyName                                |            52 |               52 |                      50 |
| curation: driver.fullName                                  |             4 |                4 |                       0 |
| curation: driver.givenName                                 |            52 |               52 |                      50 |
| curation: driver.nationality                               |            52 |               52 |                      50 |
| curation: driver.permanentNumber                           |           102 |              102 |                      96 |
| curation: driver.placeOfBirth                              |            34 |               34 |                      32 |
| curation: driver.shortCode                                 |            94 |               94 |                      88 |
| date: event endDate                                        |           119 |              119 |                     125 |
| date: event startDate                                      |           119 |              119 |                     125 |
| date: season endDate                                       |             2 |                2 |                       2 |
| date: season startDate                                     |             2 |                2 |                       2 |
| label: contentVersion (catalog decision-date label)        |           131 |              131 |                     124 |
| name: display name                                         |            15 |               15 |                      17 |
| name: event circuitName (circuit registry name)            |            15 |               15 |                      15 |
| zone: event timezone                                       |           119 |              119 |                     125 |
| **Total leaves**                                           |      **1639** |         **1639** |                **1614** |
| **Unclassified**                                           |         **0** |            **0** |                   **0** |
| raceStartTime changed                                      |             0 |                0 |                       0 |

Fields marked "unverified value removed" are fixture values from the parent
revisions that no source confirms (see the README). The catalog pin changes are
the new revision's identifiers.

## Field-level changes per driver, team and circuit

Taken from the child revision against its parent; identical for staging and
production. `∅` means absent. Every event profile and binding is unchanged.

### Drivers (30)

- alexander-albon: countryCode ∅→TH; dateOfBirth ∅→1996-03-23; familyName
  ∅→Albon; givenName ∅→Alexander; nationality ∅→Thai; permanentNumber ∅→23;
  placeOfBirth ∅→London; shortCode ∅→ALB
- andrea-kimi-antonelli: countryCode ∅→IT; dateOfBirth ∅→2006-08-25; familyName
  ∅→Antonelli; givenName ∅→Andrea Kimi; nationality ∅→Italian; permanentNumber
  ∅→12; placeOfBirth ∅→Bologna; shortCode ∅→ANT
- arvid-lindblad: countryCode ∅→GB; dateOfBirth ∅→2007-08-08; familyName
  ∅→Lindblad; givenName ∅→Arvid; nationality ∅→British; permanentNumber ∅→41;
  placeOfBirth ∅→London; shortCode ∅→LIN
- ayumu-iwasa: countryCode ∅→JP; dateOfBirth ∅→2001-09-22; familyName ∅→Iwasa;
  givenName ∅→Ayumu; nationality ∅→Japanese; permanentNumber ∅→36; shortCode
  ∅→IWA
- carlos-sainz: countryCode ∅→ES; dateOfBirth ∅→1994-09-01; familyName ∅→Sainz;
  givenName ∅→Carlos; nationality ∅→Spanish; permanentNumber ∅→55; placeOfBirth
  ∅→Madrid; shortCode ∅→SAI
- colton-herta: countryCode ∅→US; dateOfBirth ∅→2000-03-30; familyName ∅→Herta;
  givenName ∅→Colton; nationality ∅→American; permanentNumber ∅→25; shortCode
  ∅→HER
- dino-beganovic: countryCode ∅→SE; dateOfBirth ∅→2004-01-19; familyName
  ∅→Beganovic; givenName ∅→Dino; nationality ∅→Swedish; permanentNumber ∅→38;
  shortCode ∅→BEG
- esteban-ocon: countryCode ∅→FR; dateOfBirth ∅→1996-09-17; familyName ∅→Ocon;
  givenName ∅→Esteban; nationality ∅→French; permanentNumber ∅→31; placeOfBirth
  ∅→Évreux; shortCode ∅→OCO
- fernando-alonso: countryCode ∅→ES; dateOfBirth ∅→1981-07-29; familyName
  ∅→Alonso; givenName ∅→Fernando; nationality ∅→Spanish; permanentNumber ∅→14;
  placeOfBirth ∅→Oviedo; shortCode ∅→ALO
- franco-colapinto: placeOfBirth Pilar→Buenos Aires
- frederik-vesti: countryCode ∅→DK; dateOfBirth ∅→2002-01-13; familyName
  ∅→Vesti; givenName ∅→Frederik; nationality ∅→Danish; permanentNumber ∅→72;
  shortCode ∅→VES
- gabriel-bortoleto: countryCode ∅→BR; dateOfBirth ∅→2004-10-14; familyName
  ∅→Bortoleto; givenName ∅→Gabriel; nationality ∅→Brazilian; permanentNumber
  ∅→5; placeOfBirth ∅→São Paulo; shortCode ∅→BOR
- isack-hadjar: countryCode ∅→FR; dateOfBirth ∅→2004-09-28; familyName ∅→Hadjar;
  givenName ∅→Isack; nationality ∅→French; permanentNumber ∅→6; placeOfBirth
  ∅→Paris; shortCode ∅→HAD
- jack-doohan: countryCode AU→∅; dateOfBirth 2003-01-20→∅; familyName Doohan→∅;
  givenName Jack→∅; nationality Australian→∅; permanentNumber 7→∅; placeOfBirth
  Gold Coast→∅; shortCode DOO→∅
- jak-crawford: countryCode ∅→US; dateOfBirth ∅→2005-05-02; familyName
  ∅→Crawford; givenName ∅→Jak; nationality ∅→American; permanentNumber ∅→34;
  shortCode ∅→CRA
- lance-stroll: countryCode ∅→CA; dateOfBirth ∅→1998-10-29; familyName ∅→Stroll;
  givenName ∅→Lance; nationality ∅→Canadian; permanentNumber ∅→18; placeOfBirth
  ∅→Montreal; shortCode ∅→STR
- lando-norris: permanentNumber ∅→1
- leonardo-fornaroli: countryCode ∅→IT; dateOfBirth ∅→2004-12-03; familyName
  ∅→Fornaroli; givenName ∅→Leonardo; nationality ∅→Italian; permanentNumber
  ∅→67; shortCode ∅→FOR
- liam-lawson: countryCode ∅→NZ; dateOfBirth ∅→2002-02-11; familyName ∅→Lawson;
  givenName ∅→Liam; nationality ∅→New Zealander; permanentNumber ∅→30;
  placeOfBirth ∅→Hastings; shortCode ∅→LAW
- luke-browning: countryCode ∅→GB; dateOfBirth ∅→2002-01-31; familyName
  ∅→Browning; givenName ∅→Luke; nationality ∅→British; permanentNumber ∅→46;
  shortCode ∅→BRO
- max-verstappen: permanentNumber ∅→3
- nico-hulkenberg: countryCode ∅→DE; dateOfBirth ∅→1987-08-19; familyName
  ∅→Hülkenberg; givenName ∅→Nico; nationality ∅→German; permanentNumber ∅→27;
  placeOfBirth ∅→Emmerich am Rhein; shortCode ∅→HUL
- oliver-bearman: countryCode ∅→GB; dateOfBirth ∅→2005-05-08; familyName
  ∅→Bearman; givenName ∅→Oliver; nationality ∅→British; permanentNumber ∅→87;
  placeOfBirth ∅→Chelmsford; shortCode ∅→BEA
- paul-aron: countryCode ∅→EE; dateOfBirth ∅→2004-02-04; familyName ∅→Aron;
  givenName ∅→Paul; nationality ∅→Estonian; permanentNumber ∅→61; shortCode
  ∅→ARO
- pierre-gasly: countryCode ∅→FR; dateOfBirth ∅→1996-02-07; familyName ∅→Gasly;
  givenName ∅→Pierre; nationality ∅→French; permanentNumber ∅→10; placeOfBirth
  ∅→Rouen; shortCode ∅→GAS
- rafael-camara: countryCode ∅→BR; dateOfBirth ∅→2005-05-05; familyName
  ∅→Camara; fullName Rafael Câmara→Rafael Camara; givenName ∅→Rafael;
  nationality ∅→Brazilian; permanentNumber ∅→51; placeOfBirth ∅→Recife;
  shortCode ∅→CAM
- ryo-hirakawa: countryCode ∅→JP; dateOfBirth ∅→1994-03-07; familyName
  ∅→Hirakawa; givenName ∅→Ryo; nationality ∅→Japanese; permanentNumber ∅→50;
  shortCode ∅→HIR
- sergio-perez: countryCode ∅→MX; dateOfBirth ∅→1990-01-26; familyName ∅→Pérez;
  givenName ∅→Sergio; nationality ∅→Mexican; permanentNumber ∅→11; placeOfBirth
  ∅→Guadalajara; shortCode ∅→PER
- valtteri-bottas: countryCode ∅→FI; dateOfBirth ∅→1989-08-28; familyName
  ∅→Bottas; givenName ∅→Valtteri; nationality ∅→Finnish; permanentNumber ∅→77;
  placeOfBirth ∅→Nastola; shortCode ∅→BOT
- yuki-tsunoda: countryCode ∅→JP; dateOfBirth ∅→2000-05-11; familyName
  ∅→Tsunoda; givenName ∅→Yuki; nationality ∅→Japanese; permanentNumber ∅→22;
  shortCode ∅→TSU

### Constructors (9)

- alpine: colorPrimary #0093cc→#00a1e8; name Alpine→Alpine F1 Team
- aston-martin: colorPrimary ∅→#229971; countryCode ∅→GB; nationality ∅→British;
  shortName ∅→Aston Martin
- cadillac: colorPrimary ∅→#aaaaad; countryCode ∅→US; name Cadillac→Cadillac F1
  Team; nationality ∅→American; shortName ∅→Cadillac
- haas: colorPrimary ∅→#dee1e2; countryCode ∅→US; name Haas→Haas F1 Team;
  nationality ∅→American; shortName ∅→Haas
- mercedes: colorPrimary #00a19c→#27f4d2
- racing-bulls: colorPrimary ∅→#6692ff; countryCode ∅→IT; name Racing Bulls→RB
  F1 Team; nationality ∅→Italian; shortName ∅→Racing Bulls
- red-bull: colorPrimary #1e41ff→#3671c6
- sauber: biography Stable constructor identity used to demonstrate cross-season
  rebranding in fixtures.→∅; colorPrimary #52e252→#ff2d00; countryCode CH→DE;
  nationality Swiss→German
- williams: colorPrimary ∅→#1868db; countryCode ∅→GB; nationality ∅→British;
  shortName ∅→Williams

### Circuits (24)

- albert-park: cornerCount 14→∅; direction clockwise→∅; lapRecord
  ∅→{"driverId":"charles-leclerc","timeMillis":79813,"year":2024}; name Albert
  Park Circuit→Albert Park Grand Prix Circuit
- baku: country ∅→Azerbaijan; countryCode ∅→AZ; firstGrandPrixYear ∅→2016;
  lapRecord ∅→{"driverId":"charles-leclerc","timeMillis":103009,"year":2019};
  latitude ∅→40.3725; lengthMeters ∅→6003; locality ∅→Baku; longitude ∅→49.8533
- barcelona-catalunya: country ∅→Spain; countryCode ∅→ES; firstGrandPrixYear
  ∅→1991; lapRecord
  ∅→{"driverId":"oscar-piastri","timeMillis":75743,"year":2025}; latitude
  ∅→41.57; lengthMeters ∅→4657; locality ∅→Barcelona; longitude ∅→2.26111
- circuit-of-the-americas: country ∅→USA; countryCode ∅→US; firstGrandPrixYear
  ∅→2012; lapRecord
  ∅→{"driverId":"charles-leclerc","timeMillis":96169,"year":2019}; latitude
  ∅→30.1328; lengthMeters ∅→5513; locality ∅→Austin; longitude ∅→-97.6411
- gilles-villeneuve: country ∅→Canada; countryCode ∅→CA; firstGrandPrixYear
  ∅→1978; lapRecord
  ∅→{"driverId":"valtteri-bottas","timeMillis":73078,"year":2019}; latitude
  ∅→45.5; lengthMeters ∅→4361; locality ∅→Montreal; longitude ∅→-73.5228
- hermanos-rodriguez: country ∅→Mexico; countryCode ∅→MX; firstGrandPrixYear
  ∅→1963; lapRecord
  ∅→{"driverId":"valtteri-bottas","timeMillis":77774,"year":2021}; latitude
  ∅→19.4042; lengthMeters ∅→4304; locality ∅→Mexico City; longitude ∅→-99.0907
- hungaroring: country ∅→Hungary; countryCode ∅→HU; firstGrandPrixYear ∅→1986;
  lapRecord ∅→{"driverId":"lewis-hamilton","timeMillis":76627,"year":2020};
  latitude ∅→47.5789; lengthMeters ∅→4381; locality ∅→Budapest; longitude
  ∅→19.2486
- jeddah-corniche: country ∅→Saudi Arabia; countryCode ∅→SA; firstGrandPrixYear
  ∅→2021; lapRecord
  ∅→{"driverId":"lewis-hamilton","timeMillis":90734,"year":2021}; latitude
  ∅→21.6319; lengthMeters ∅→6174; locality ∅→Jeddah; longitude ∅→39.1044
- jose-carlos-pace: country ∅→Brazil; countryCode ∅→BR; firstGrandPrixYear
  ∅→1973; lapRecord
  ∅→{"driverId":"valtteri-bottas","timeMillis":70540,"year":2018}; latitude
  ∅→-23.7036; lengthMeters ∅→4309; locality ∅→São Paulo; longitude ∅→-46.6997
- las-vegas-strip: country ∅→USA; countryCode ∅→US; firstGrandPrixYear ∅→2023;
  lapRecord ∅→{"driverId":"max-verstappen","timeMillis":93365,"year":2025};
  latitude ∅→36.1147; lengthMeters ∅→6201; locality ∅→Las Vegas; longitude
  ∅→-115.173; name Las Vegas Strip Circuit→Las Vegas Strip Street Circuit
- lusail: country ∅→Qatar; countryCode ∅→QA; firstGrandPrixYear ∅→2021;
  lapRecord ∅→{"driverId":"lando-norris","timeMillis":82384,"year":2024};
  latitude ∅→25.49; lengthMeters ∅→5419; locality ∅→Lusail; longitude ∅→51.4542
- madrid: country ∅→Spain; countryCode ∅→ES; firstGrandPrixYear ∅→2026;
  lapRecord ∅→{"driverId":"george-russell","timeMillis":95587,"year":2026};
  latitude ∅→40.46528; lengthMeters ∅→5414; locality ∅→Madrid; longitude
  ∅→-3.61528
- marina-bay: country ∅→Singapore; countryCode ∅→SG; firstGrandPrixYear ∅→2008;
  lapRecord ∅→{"driverId":"lewis-hamilton","timeMillis":93808,"year":2025};
  latitude ∅→1.2914; lengthMeters ∅→4927; locality ∅→Marina Bay; longitude
  ∅→103.864
- miami: country ∅→USA; countryCode ∅→US; firstGrandPrixYear ∅→2022; lapRecord
  ∅→{"driverId":"max-verstappen","timeMillis":89708,"year":2023}; latitude
  ∅→25.9581; lengthMeters ∅→5412; locality ∅→Miami; longitude ∅→-80.2389
- monaco: cornerCount 19→∅; direction clockwise→∅; lapRecord
  ∅→{"driverId":"lewis-hamilton","timeMillis":72909,"year":2021}; longitude
  7.4206→7.42056
- monza: cornerCount 11→∅; direction clockwise→∅; lapRecord
  ∅→{"driverId":"lando-norris","timeMillis":80901,"year":2025}; longitude
  9.2811→9.28111; name Autodromo Nazionale Monza→Autodromo Nazionale di Monza
- sepang: country ∅→Malaysia; countryCode ∅→MY; firstGrandPrixYear ∅→1999;
  lapRecord ∅→{"driverId":null,"timeMillis":94080,"year":2017}; latitude
  ∅→2.76083; lengthMeters ∅→5543; locality ∅→Kuala Lumpur; longitude ∅→101.738
- shanghai: country ∅→China; countryCode ∅→CN; firstGrandPrixYear ∅→2004;
  lapRecord ∅→{"driverId":null,"timeMillis":92238,"year":2004}; latitude
  ∅→31.3389; lengthMeters ∅→5451; locality ∅→Shanghai; longitude ∅→121.22
- silverstone: cornerCount 18→∅; country United Kingdom→UK; direction
  clockwise→∅; lapRecord
  ∅→{"driverId":"max-verstappen","timeMillis":87097,"year":2020}; latitude
  52.0733→52.0786; longitude -1.0142→-1.01694
- spa-francorchamps: cornerCount 19→∅; direction clockwise→∅; lapRecord
  {"driverId":"max-verstappen","timeMillis":106286,"year":2020}→{"driverId":"sergio-perez","timeMillis":104701,"year":2024};
  locality Stavelot→Spa; longitude 5.9714→5.97139
- spielberg: country ∅→Austria; countryCode ∅→AT; firstGrandPrixYear ∅→1970;
  lapRecord ∅→{"driverId":"oscar-piastri","timeMillis":67924,"year":2025};
  latitude ∅→47.2197; lengthMeters ∅→4326; locality ∅→Spielberg; longitude
  ∅→14.7647
- suzuka: cornerCount 18→∅; direction clockwise→∅; lapRecord
  ∅→{"driverId":"andrea-kimi-antonelli","timeMillis":90965,"year":2025}; name
  Suzuka International Racing Course→Suzuka Circuit
- yas-marina: country ∅→UAE; countryCode ∅→AE; firstGrandPrixYear ∅→2009;
  lapRecord ∅→{"driverId":null,"timeMillis":85637,"year":2024}; latitude
  ∅→24.4672; lengthMeters ∅→5281; locality ∅→Abu Dhabi; longitude ∅→54.6031
- zandvoort: country ∅→Netherlands; countryCode ∅→NL; firstGrandPrixYear ∅→1952;
  lapRecord ∅→{"driverId":"lewis-hamilton","timeMillis":71097,"year":2021};
  latitude ∅→52.3888; lengthMeters ∅→4259; locality ∅→Zandvoort; longitude
  ∅→4.54092; name Circuit Zandvoort→Circuit Park Zandvoort
