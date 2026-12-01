# Tien — webapp met ingebouwde AI

Deze map is de webversie van Tien. Hij staat op GitHub Pages en bewaart je lijstjes en chatgesprekken alleen lokaal in de browser van dit toestel. Er is geen account en geen database.

Live: <https://artboot2601.github.io/tien/>

## Wat er in zit

- Precies 10 regels per dag, met automatisch lokaal opslaan in de browser (`localStorage`).
- **Ingebouwde AI (zonder API-key nodig):**
  - **AI-coach chat** (`✦ Coach`): praat over je dag, reflecteer of krijg hulp als je even geen 10 dingen weet.
  - **Dagelijkse reflectie** (`✦ Een woord terug`): een warme, korte reactie op je lijstje van vandaag.
  - **AI-weekoverzicht**: vat je afgelopen week samen met terugkerende thema's.
- Ochtendpoort: tussen 06:00 en 12:00 opent de app met de lijst van gisteren, kaart voor kaart. Instelbaar in Instellingen.
- Streak, confetti, mijlpalen (3/7/14/30/50/100/200/365 dagen).
- Stemming 1–5 met grafiek, weekstrip en terugkerende woorden.
- Archief, teruglezen en tekstexport.
- Installeerbaar vanaf het beginscherm via “Toevoegen aan beginscherm”.

## Opslag & privacy

- Geen database, geen account en geen inloggen.
- Lijstjes, instellingen en je coach-gesprek blijven in `localStorage` van deze browser.
- Alleen wanneer jij op een AI-knop drukt of een bericht stuurt naar de Coach, wordt dat bericht verstuurd naar de AI-proxy (`https://tien-ai.art-wolff2000.workers.dev/api/ai`) om een antwoord te genereren; er wordt niets opgeslagen op een server.
- Maak af en toe een back-up via **Instellingen → Download mijn lijstjes (tekst)**.
