# Tien — webapp

Deze map is de webversie van Tien. Hij staat op GitHub Pages en bewaart je lijstjes alleen in de browser van dit toestel. Er is geen account, geen database en geen server van mij tussen.

Live: <https://artboot2601.github.io/tien/>

## Wat er in zit

- Precies 10 regels per dag, met automatisch opslaan in de browser.
- Ochtendpoort: tussen 06:00 en 12:00 opent de app met de lijst van gisteren, kaart voor kaart. Instelbaar in Instellingen.
- Streak, confetti, mijlpalen (3/7/14/30/50/100/200/365 dagen).
- Stemming 1–5 met grafiek, weekoverzicht en terugkerende woorden.
- Optionele gratis AI-reflectie per dag en weekoverzicht per week, via Groq of Google Gemini.
- Archief, teruglezen en tekstexport.
- Installeerbaar vanaf het beginscherm via “Toevoegen aan beginscherm”.

Een browser kan apps op iOS niet écht blokkeren en heeft geen beginscherm-widget. De leespoort werkt binnen de webapp; sluit je de browser, dan is de blokkade weg.

## Opslag

Je lijstjes staan in `localStorage` van deze browser. Dat betekent:

- Geen account en geen inloggen nodig.
- Geen sync tussen je telefoon en je iPad.
- Wis je de browsergegevens, dan ben je je lijstjes kwijt. Maak daarom af en toe een back-up via **Instellingen → Download mijn lijstjes (tekst)**.
- Vanaf het beginscherm geopend? Dan blijven de gegevens meestal staan zolang je de app niet verwijdert.

## AI (optioneel)

Standaard staat **Groq** klaar. Dat is gratis, vraagt geen creditcard en geen Google-leeftijdscheck.

1. Open <https://console.groq.com/keys>.
2. Maak een gratis account aan en klik op **Create API Key**.
3. Kopieer de key (begint met `gsk_`).
4. Open Tien → **Instellingen → Slimme reflectie**.
5. Kies **Groq**, plak de key en kies een model. **Llama 3.3 70B** geeft de mooiste teksten; **Llama 3.1 8B** is sneller.

De key staat alleen in je browser (localStorage). Pas als jij op een knop drukt, gaan je eigen woorden naar Groq. Zonder key werkt de app gewoon door.

Google Gemini kan ook, maar Google kan daarbij om leeftijdsverificatie vragen. Kies in dat geval in de app voor **Google Gemini** en gebruik een key van <https://aistudio.google.com/app/apikey>.

## Gegevens en updates

- Lijstjes, instellingen, AI-key en “vandaag al gelezen” staan in de browser.
- Export: **Instellingen → Download mijn lijstjes (tekst)**.
- Er zijn geen secrets in de repo.

## Bron

Deze bestanden worden vanuit `web/tien-web` naar de `docs/`-map van de `tien`-repo gekopieerd. GitHub Pages serveert `docs/` op bovenstaande URL.
