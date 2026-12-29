# Glass Rooms

## Revisió 1.2.5

**1.2.5:** el mateix contingut que la 1.2.4, publicat de nou perquè Home Assistant detecti l'actualització. Les novetats són les de la 1.2.4.

**Novetats 1.2.4 (servidor i app per a iPad):** climatització i electrodomèstics. Cal actualitzar el servidor i l'app; la configuració anterior continua sent vàlida.

- **Climatització (pàgina nova):** un aparell `climate.*`, com un Dyson que escalfa, amb el mateix termòstat circular que l'escalfador: temperatura objectiu, modes, encesa, oscil·lació i mode nocturn. A la pàgina següent, les velocitats, el sentit de l'aire, l'apagada automàtica, l'angle d'oscil·lació i la qualitat de l'aire.
- **Electrodomèstics (pàgina nova):** els aparells de la nova opció `appliances` (per exemple un forn i una fregidora d'aire), amb una targeta de controls i una d'estat. Engegar-los demana confirmació.
- **Ventiladors i escalfador:** els temporitzadors, els números i els interruptors de cada aparell es canvien des de la seva pàgina. El mode i la direcció d'un ventilador s'obren en una llista.
- **Dominis nous amb ordres:** `climate`, `number`, `input_number`, `select`, `input_select`, `button` i `input_button`; per a `fan`, també l'oscil·lació, la direcció i els modes. Totes les ordres han de ser a `verified_actions`.
- **Temperatura interior més fiable:** els sensors de l'escalfador, dels electrodomèstics i de fora (`outdoor_entity_ids`) ja no compten a la mitjana de casa ni surten a Clima.
- **Temperatura exterior** també des d'un sensor, si no hi ha cap entitat `weather.*`.

La configuració és a [APP_IOS.md](docs/APP_IOS.md#climatització-i-electrodomèstics-des-de-124).

**1.2.3 (app per a iPad):** una revisió visual completa de totes les pàgines, en horitzontal i en vertical i en els dos estils.

- **Seguretat:** les portes i finestres són a la primera pàgina, al costat de l'alarma, en rajoles amb una icona de porta o de finestra, el nom, l'estat i des de quan. Les obertes surten primer i en vermell. Les bateries van sota l'alarma i la càmera passa a la pàgina següent.
- **Escalfador:**
  - la segona pàgina té dues targetes: «Dades» i «Interruptors»;
  - els noms dels sensors Ariston surten en català, per exemple «Dutxes disponibles» o «Temperatura de procés»;
  - els interruptors de l'escalfador tenen un interruptor de veritat quan estan verificats;
  - les temperatures es mostren igual a tot arreu («51°»);
  - en vertical, el dial és més gran.
- **Ventiladors i comandaments:**
  - també en dues columnes en vertical;
  - sense subtítols repetits;
  - un ventilador apagat ja no mostra «Velocitat: 0 %».
- **Calaixos:**
  - ja no mostren l'ID de cada entitat (es pot veure a l'informe de verificació);
  - cada motiu de bloqueig surt una sola vegada.
- **Resum:** cap en una sola pàgina.
- **Paginació:** una llista llarga omple el final d'una pàgina abans de continuar a la següent. A les gràfiques petites del vertical, el valor actual ja no tapa el màxim i el mínim.

**1.2.2 (app per a iPad):**

- **Sense desplaçament vertical:** cap pàgina es desplaça amunt i avall. Si el contingut no hi cap, continua en una pàgina següent: es passa lliscant el dit cap als costats o tocant els punts de sota, com a la pantalla d'inici d'iOS. El títol de la pàgina es queda fix. Les targetes llargues es parteixen entre pàgines i un títol de secció no queda mai sol al final d'una pàgina. Els calaixos laterals sí que es continuen desplaçant.
- **Escalfador:** un termòstat circular al centre de la pàgina. L'arc il·luminat arriba fins a la temperatura objectiu, que es canvia arrossegant el dit per l'anell o amb − i +. Un arc interior i una marca indiquen a quina temperatura és l'aigua ara. A l'esquerra hi ha la temperatura de l'aigua, si està escalfant i el mode; a la dreta, l'encesa i el mode absència; a sota, els modes. La informació i els sensors passen a la pàgina següent.
- En vertical, la data amb la temperatura de Barcelona ja no trepitja les gràfiques petites.

**1.2.1:** a l'app per a iPad, la pàgina Aparells es divideix en tres pàgines, cadascuna amb el seu botó a la navegació: **Escalfador** (els controls i, en una segona targeta, tota la informació i els sensors), **Ventiladors** (una targeta per ventilador, amb el llum del mateix nom, com els CREATE) i **Comandaments** (una targeta per cada dispositiu d'un emissor: per exemple, la tele i la llum de sostre apreses al mateix `remote.*` surten per separat). Els botons de la navegació són una mica més petits perquè n'hi càpiguen nou.

**Migració des de 1.1.x:** el panell web ja no existeix. Glass Rooms és ara un servidor d'API per a l'[app nativa per a iPad](docs/APP_IOS.md), que és l'única manera d'accedir-hi. Les opcions no canvien: l'app s'identifica amb el mateix `panel_pin` (o `app_token`). Si obries el panell amb Safari, instal·la l'app i introdueix-hi l'adreça del panell i el PIN. Les rutes `/api/login` i `/api/logout`, la cookie de sessió i els fitxers HTML, CSS, JavaScript i SVG s'han retirat; qualsevol petició a l'API sense `Authorization: Bearer` es rebutja.

**Migració des de 1.0.x:** a les opcions privades de Glass Rooms, elimina `panel_password` i configura `panel_pin` amb un PIN nou de 6 a 8 dígits. Desa les opcions i reinicia l'aplicació. Si falta `panel_pin`, el servidor no arrenca. El PIN d'alarma, si n'hi ha, continua sent independent.

**1.2.0 (app per a iPad):**

- **Estil Jarvis:** a Ajustos es tria entre «Nit càlida» (negre i ambre) i «Jarvis» (pantalla de dades blau cian, amb graella, anells i resplendor). Tots dos tenen versió de dia i de nit, i totes les pàgines funcionen amb tots dos.
- **Ajustos és una pàgina** sencera, amb Aparença, Pantalla i Connexió.
- **Pantalla:** el temps sense tocar-la abans d'apagar-se es pot escriure en segons (de 5 a 86 400) o triar d'una llista. En passar el temps, l'app deixa la pantalla negra i amb la brillantor al mínim, i el bloqueig automàtic d'iOS la bloqueja després. Tocar-la només l'encén.
- **Brillantor i escalfor de tots els llums** (els Philips Hue i qualsevol llum que publiqui brillantor o temperatura de color) amb dos controls lliscants a la pàgina d'estances, i els mateixos per a tots els llums d'una estança al seu calaix. Canvien els llums encesos; si no n'hi ha cap d'encès, s'encenen tots amb aquell valor.
- **Pàgina Aparells:**
  - l'**escalfador**, amb la temperatura actual, la temperatura objectiu (botons − i +), l'encesa, el mode, el mode absència i tots els atributs que publica, més els sensors del mateix aparell;
  - els **ventiladors** (per exemple CREATE), amb interruptor i un botó per a cada velocitat, de l'1 al 6;
  - els **comandaments** d'infrarojos o ràdio (la tele, la llum de sostre…), amb tots els botons configurats a `remote_buttons` (ara fins a 48 per comandament).
- **Preu de la llum (PVPC):** preu actual en cèntims per kWh, gràfica de les 24 hores amb línies de màxim i mínim, mínim, màxim i mitjana del dia, i l'hora marcada com a **vall**, **normal** o **alta** (les 8 hores més barates, les 8 més cares i la resta). També els preus de l'endemà quan Red Eléctrica els publica.
- **Temperatura de Barcelona** (o de qualsevol entitat `weather.*`) al costat de la data i a la pàgina de Clima.
- **Clima:** períodes d'1, 3, 6, 12, 24 i 48 hores i de 7, 14 i 30 dies.
- **Gràfiques de la portada** amb el valor actual i línies discontínues amb el màxim i el mínim del període.
- **Alarma:** el PIN es marca amb un teclat numèric de botons grans a la mateixa pantalla, sense el teclat d'iOS.
- S'ha retirat el canvi de pàgina lliscant el dit.

Les versions anteriors es descriuen a l'[historial de l'app](docs/APP_IOS.md#historial).

## Què és

Un servidor local per a Home Assistant OS i una app nativa per a l'iPad mini 1 amb iOS 9.3.5, pensada per tenir-la fixa a la paret. L'app parla només amb el servidor de Glass Rooms, i el servidor parla amb Home Assistant per l'API interna de Supervisor. El token de Supervisor no surt mai del servidor.

L'inventari és dinàmic i no incorpora IDs de cap instància. Afegeix les llums a `light_entity_ids` i altres entitats a `entity_ids`, directament a les opcions de l'aplicació a Home Assistant. `room_assignments` les situa a les habitacions i `verified_actions` declara quines accions poden aparèixer quan Home Assistant publica el servei corresponent. Totes les accions comencen bloquejades i el panell no substitueix les dades absents per valors inventats.

El servidor rep els canvis d'estat per WebSocket des de Home Assistant i els comunica a l'app; una lectura periòdica fa de recuperació si el flux cau. Abans de cada ordre torna a llegir l'estat i els serveis de Home Assistant.

## Com començar

1. Quan siguis a casa, segueix [la instal·lació a Home Assistant OS](docs/INSTALLACIO.md). El servidor té el seu propi port, inicialment `8099`.
2. Compila i instal·la [l'app per a iPad](docs/APP_IOS.md) i introdueix-hi l'adreça del panell i el PIN.
3. Completa [la validació de dispositius i de l'iPad](docs/VALIDACIO.md) abans d'habilitar cada control.

Per provar l'app a l'ordinador sense Home Assistant: `python3 glass_rooms/server.py --preview --port 8099` obre una API de només lectura a `127.0.0.1:8099` (amb `--lan-preview --demo-lights`, accessible des de la LAN i amb vuit llums ficticis). No consulta Home Assistant i rebutja totes les ordres.

## Fitxers i guies

| Element | Contingut |
|---|---|
| `glass_rooms/` | Aplicació local per a Home Assistant OS: configuració, imatge i servidor d'API |
| `ios/` · [App per a iPad](docs/APP_IOS.md) | Client natiu UIKit per a iOS 9: compilació sense Xcode, sideload i configuració |
| [Instal·lació](docs/INSTALLACIO.md) | Còpia de seguretat, accés local, autenticació i connexió |
| [Validació](docs/VALIDACIO.md) | Proves per entitat, activació de controls i proves sobre l'iPad real |
| [Inventari i preguntes pendents](docs/INVENTARI.md) | Abast exacte i decisions que falten |
| [Arquitectura](docs/ARQUITECTURA.md) | Flux de dades, permisos i límits |
| [Manteniment](docs/MANTENIMENT.md) | Errors habituals, actualització, reversió i retirada |
| [Proves locals](docs/PROVES_LOCALS.md) | Què s'ha comprovat a l'ordinador i què no |

Les habitacions són una estructura de navegació, no un mapa de dispositius confirmat. No s'infereixen membres dels grups ZHA, el reproductor de sala no s'etiqueta com a Sonos i el script d'alarma no s'executa.
