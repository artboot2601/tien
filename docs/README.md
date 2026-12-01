# Tien — webapp

Deze map is de webversie van Tien. Hij staat op GitHub Pages en gebruikt jouw eigen gratis Supabase-project als database. Er staat geen server van mij tussen; je lijstjes vallen onder je eigen Supabase-account.

Live: <https://artboot2601.github.io/tien/>

## Wat er in zit

- Precies 10 regels per dag, met automatisch opslaan.
- Ochtendpoort: tussen 06:00 en 12:00 opent de app met de lijst van gisteren, kaart voor kaart. Instelbaar in Instellingen.
- Streak, confetti, mijlpalen (3/7/14/30/50/100/200/365 dagen).
- Stemming 1–5 met grafiek, weekoverzicht en terugkerende woorden.
- Optionele gratis AI-reflectie per dag en weekoverzicht per week, via Groq of Google Gemini.
- Archief, teruglezen en tekstexport.
- Installeerbaar vanaf het beginscherm via “Toevoegen aan beginscherm”.

Een browser kan apps op iOS niet écht blokkeren en heeft geen beginscherm-widget. De leespoort werkt binnen de webapp; sluit je de browser, dan is de blokkade weg.

## Supabase eenmalig instellen

1. Maak een gratis project op <https://supabase.com/>.
2. Open **SQL Editor**, plak de inhoud van `supabase/schema.sql` en klik op **Run**.
3. Open **Project Settings → API**. Kopieer:
   - **Project URL** (`https://xxxx.supabase.co`)
   - **anon / public key** (`eyJhbGciOi...`)
4. Open de webapp. Op het eerste scherm plak je die twee waarden. Ze blijven alleen in deze browser bewaard.
5. Maak een account met email en wachtwoord. Als Supabase emailbevestiging aan heeft staan, bevestig dan eerst de mail en log daarna in.

De anon key is geen geheim: Supabase gebruikt hem voor elke client. De beveiliging zit in Row Level Security; elk account ziet alleen eigen rijen.

Supabase vraagt geen leeftijdsverificatie; je logt in met GitHub, Google, Apple of email. Een andere gratis database (Firebase, Neon, Turso, MongoDB Atlas) kan ook, maar elke gedeelde database vereist een account. Zonder account is er geen sync tussen toestellen; dan blijft alleen opslag in de browser over.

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

- Lijstjes staan in Supabase, niet in GitHub.
- Instellingen, API-key en “vandaag al gelezen” staan in de browser. Wis je browsergegevens, dan moet je die opnieuw invullen; je lijstjes blijven dan gewoon in Supabase.
- Met dezelfde Supabase-login zie je alles terug op een andere telefoon of browser.
- Export: **Instellingen → Download mijn lijstjes (tekst)**.

## Bron

Deze bestanden worden vanuit `ios/Tien`-achtige structuur naar de `docs/`-map van de `tien`-repo gekopieerd. GitHub Pages serveert `docs/` op bovenstaande URL. Er zijn geen secrets in de repo.
