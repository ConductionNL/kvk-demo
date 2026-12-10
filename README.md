# KVK demo

> **Deze repository is vervangen door [ConductionNL/workspace-demo](https://github.com/ConductionNL/workspace-demo).** Daar start je de KVK-demo met `./demo up kvk`, naast de andere voorbeeldorganisaties. Deze repository blijft alleen ter naslag en wordt niet meer bijgewerkt.


Een demo-omgeving voor het Handelsregister, in de huisstijl van KVK. Je start hem met één commando op je eigen
machine. Daarin zit Nextcloud met Dossiq (zaken), Pipelinq (klantcontact), OpenRegister (registers), Launchpad
(startpagina's) en Thematiq (huisstijl). De zaaktypen voor inschrijven, wijzigen en kwaliteit van het Handelsregister
zijn geladen, met vijf uitgewerkte scenario's.

> **Dit is een mock-up.** De huisstijl van KVK is gebruikt met toestemming voor een hackathon; gebruik in productie
> vraagt toestemming van KVK. Alle namen, nummers en gegevens zijn verzonnen.
>
> Het logo is van KVK en is met toestemming gebruikt voor een hackathon.

## Starten

Je hebt Docker met Docker Compose nodig, en ongeveer 4 GB vrij geheugen.

```sh
git clone https://github.com/ConductionNL/kvk-demo
cd kvk-demo
docker compose up -d
```

Open daarna [http://localhost:8080](http://localhost:8080). De eerste start duurt ongeveer een minuut. De images
bevatten de geïnstalleerde demo, dus er wordt niets meer geïnstalleerd.

Keycloak draait naast Nextcloud op [http://localhost:8082](http://localhost:8082). Je logt in met je
gebruikersnaam en wachtwoord, of via de knop "Inloggen met KVK-account". Die knop logt in via Keycloak,
dat in deze demo het KVK-account nabootst.

De demo leeft in de containers. Met `docker compose down` gooi je hem weg; de volgende `up` begint schoon. Wil je
andere poorten, een ander wachtwoord of Engels als standaardtaal? Kopieer `.env.example` naar `.env` en pas het aan.

## Demogebruikers

Alle medewerkers hebben hetzelfde wachtwoord: `KVK-demo-2026!`. Het beheerdersaccount is `admin` met wachtwoord
`admin`.

| Gebruiker | Naam | Rol |
| --- | --- | --- |
| `sanne.verhoeven` | Sanne Verhoeven | Registratiemedewerker frontoffice |
| `yusuf.demir` | Yusuf Demir | Registratiemedewerker backoffice |
| `iris.brouwer` | Iris Brouwer | Medewerker UBO-register |
| `marco.hendriks` | Marco Hendriks | Medewerker kwaliteit Handelsregister |
| `petra.kwakman` | Petra Kwakman | Medewerker handhaving Handelsregister |
| `thomas.akkerman` | mr. Thomas Akkerman | Juridisch medewerker |
| `noor.elidrissi` | Noor El Idrissi | Medewerker afscherming en privacy |
| `lotte.degraaf` | Lotte de Graaf | Medewerker deponeringen |
| `ruud.hofstede` | Ruud Hofstede | Teamleider registratie |
| `esmee.vos` | Esmée Vos | Klantadviseur KCC |
| `bas.wolters` | Bas Wolters | Klantadviseur KCC |

Elke medewerker begint op een eigen startpagina in Launchpad, met de afspraken van vandaag, het nieuws van KVK en
de werkinstructies in de map Werkinstructies. Kies je een collega, dan zie je alleen collega's: de beheer- en
systeemaccounts (`admin`, `openregister`) staan in geen enkele groep van de medewerkers en worden niet aangeboden.

Ruud is coördinator in Dossiq en ziet het werk van het team. Esmée en Bas beantwoorden vragen van ondernemers in Pipelinq.

## De scenario's

Alle bedrijven, personen, adressen en nummers zijn verzonnen. KVK-nummers beginnen met een 9.

1. **Bakkerij De Gouden Korst start.** Fenna Roelofs bereidt haar inschrijving als eenmanszaak online voor en
   maakt een afspraak. Log in als Sanne: de inschrijving staat als lopende zaak in haar werkvoorraad. Sanne
   controleert het legitimatiebewijs en schrijft Fenna in. Later volgen een nevenvestiging, een andere volgorde
   van handelsnamen en een gewaarmerkt uittreksel voor de bank.
2. **Groenwerk Van Dijk wordt een bv.** Gerrit en Mila van Dijk hebben een vof. Notaris mr. Hanneke Oosterveld
   richt de bv op en geeft de inschrijving en de UBO's door. Log in als Yusuf: bij Mila ontbreekt een leesbaar
   legitimatiebewijs, dus Yusuf vraagt aanvullende informatie en de termijn staat stil. Iris verwerkt de
   UBO-opgave. Daarna wordt de vof uitgeschreven.
3. **Stichting Buurtkracht Oost is onvindbaar.** De gemeente meldt dat de stichting niet op het geregistreerde
   adres zit. Log in als Marco: hij zet het adres in onderzoek. Petra start de ambtshalve ontbinding. In week 6
   meldt oud-voorzitter Joris Meulenbelt een nieuw adres en een nieuw bestuur, en het voornemen vervalt.
   Thomas behandelt een bezwaar tegen de correctie.
4. **Kwakkel Advies is te laat.** Bram Kwakkel heeft de jaarrekening 2025 niet gedeponeerd. Log in als Lotte:
   de termijnbewaking meldt de bv als te laat. Bram wil daarna stoppen met een turboliquidatie, maar moet eerst
   de jaarrekening deponeren. Yusuf handelt de uitschrijving af.
5. **Nordlicht Handels opent een vestiging en wordt bedreigd.** Een Duitse GmbH opent een vestiging in
   Groningen, met Lars Bergmann als gevolmachtigde. Een maand later wordt vestigingsmanager Katja Lindner
   bedreigd. Log in als Noor: het spoedverzoek om het bezoekadres af te schermen staat bovenaan. Iris verwerkt de
   buitenlandse UBO.

Daarnaast krijgt Klusbedrijf Tim Bos een deregistratiebrief, wordt uitgeschreven en draait dat terug. Petra en
Yusuf behandelen die zaken. Esmée en Bas krijgen in Pipelinq de vragen van ondernemers, zoals die van Sem de
Bruijn, die zzp'er wil worden.

De data loopt mee met de kalender: elke dag worden de datums opnieuw berekend ten opzichte van vandaag.

## Demoregisters

De demo heeft twee nepregisters in OpenRegister, met verzonnen gegevens:

- **KVK** (register `kvk`): bedrijven (maatschappelijke activiteiten) en hun vestigingen. Naast een vaste
  testset staan hier de bedrijven uit de scenario's, zoals Groenwerk Van Dijk B.V. met KVK-nummer 90733105.
- **BRP** (register `brp`): ingeschreven personen. Naast een vaste testset staan hier de personen uit de
  scenario's, zoals Fenna Roelofs met BSN 999997002.

Zoek in Dossiq op Fenna's BSN of in Pipelinq op het KVK-nummer van Groenwerk, en je vindt dezelfde gegevens.
Er is geen koppeling met de echte KVK of de echte BRP.

## Hoe het gebouwd is

De images worden volledig in GitHub Actions gebouwd ([.github/workflows/image.yml](.github/workflows/image.yml)):

1. De `apps`-stage van de [Dockerfile](Dockerfile) zet de apps klaar. Elke app staat vast op een release of op
   een commit. Een commit wordt uit de broncode gebouwd, zodat de demo een gemergde wijziging bevat voor de
   volgende release van die app.
2. [snapshot/build.sh](snapshot/build.sh) installeert Nextcloud en laadt de demo met
   [snapshot/seed.sh](snapshot/seed.sh): de zaaktypen (`occ dossiq:package:install`), de voorbeeldset `kvk`
   (`occ openregister:example-set:install kvk`) en de startpagina's.
   Daarna blijven alleen de zaaktypen van die vier pakketten over (`bezwaar-beroep`,
   `handelsregister-inschrijving`, `handelsregister-mutaties`, `handelsregister-kwaliteit`). Dossiq installeert op
   elke omgeving ook zijn automatische pakketten en de demozaaktypen van zijn register (gemeentelijke procedures en
   Engelse voorbeeldzaken). Die horen niet in een KVK-omgeving: de seed verwijdert elk zaaktype dat de vier pakketten
   niet leveren, met de zaken van die typen. Wil je een ander pakket in de demo, zet het dan in `packages` in
   [snapshot/seed.sh](snapshot/seed.sh) en installeer het met `occ dossiq:package:install`.
3. De database en de Nextcloud-map gaan als snapshot de images in: `ghcr.io/conductionnl/kvk-demo-db` en
   `ghcr.io/conductionnl/kvk-demo`, voor amd64 en arm64.
4. Een smoketest start de demo en controleert de apps, de huisstijl, het inloggen van een medewerker, Keycloak, de
   zaaktypen en de voorbeeldzaken.

Alles wat KVK-specifiek is, zit in configuratie: de huisstijl in Thematiq, de zaaktypen als Dossiq-pakketten en de
mensen, bedrijven en zaken in de voorbeeldset. De apps zelf zijn generiek.

## Pixelmeting

Na de smoketest meet de workflow de KvK-borden uit de
[design-system](https://github.com/ConductionNL/design-system) tegen de draaiende demo, per onderdeel, met
`scripts/screens/compdiff`. De borden en de gebruikers staan in [.github/compdiff/kvk.tsv](.github/compdiff/kvk.tsv).
De stap meldt alleen en laat de build niet falen. De samenvatting van de run toont per bord het aantal vlaggen:
hoog (onderdelen die afwijken, ontbreken of te veel zijn) en midden (knoppen, velden en rijen). Het artefact
`compdiff-kvk` bevat per bord een rapport (`.md`, `.json`) en de twee schermafdrukken.

Zo meet je je eigen branch:

1. Open een draft pull request op deze repository.
2. Zet in `.github/workflows/image.yml` onder `env` de pin van je app op je branch of commit, bijvoorbeeld
   `THEMATIQ_REF: feat/mijn-wijziging`. Leeg houdt de pin uit de Dockerfile. Er zijn pinnen voor `OPENREGISTER_REF`,
   `DOSSIQ_REF`, `PIPELINQ_REF`, `THEMATIQ_REF`, `LAUNCHPAD_REF` en `DESIGN_SYSTEM_REF`.
3. Wacht op de run `Image` en lees het artefact `compdiff-kvk`. Sluit de pull request daarna; merge hem niet.

Zonder pull request kan het ook: start de workflow `Image` met de hand (Run workflow) en vul de pinnen in.

## Licentie

EUPL-1.2, zie [LICENSE](LICENSE). De huisstijl van KVK valt daar niet onder.
