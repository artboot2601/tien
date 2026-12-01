# Tien — webapp

Deze map is de webversie van Tien. Hij staat op GitHub Pages en gebruikt jouw eigen gratis Firebase-project als database. Er staat geen server van mij tussen; je lijstjes vallen onder je eigen Firebase-account.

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

## Firebase eenmalig instellen

1. Open <https://console.firebase.google.com/> en maak een gratis project, bijvoorbeeld `tien`.
2. Open **Build → Firestore Database** en klik op **Create database**. Kies **Production mode** en een regio dicht bij jou.
3. Open het tabblad **Rules**, plak de inhoud van `firebase/firestore.rules` en klik op **Publish**.
4. Open **Build → Authentication → Get started**. Zet **Email/Password** aan.
5. Open **Project settings → General → Your apps**, kies **Web** (`</>`), registreer de app en kopieer het `firebaseConfig`-blok.
6. Open de webapp. Op het eerste scherm plak je dat hele blok. Het blijft alleen in deze browser bewaard.
7. Maak in de app een account met email en wachtwoord. Bevestig eventueel de mail van Firebase.

De `apiKey` in de Firebase-config is geen geheim: Firebase gebruikt hem voor elke client. De beveiliging zit in de Firestore-regels; elk account ziet alleen zijn eigen map `users/{uid}/entries`.

Firebase gebruikt een Google-account en kan daarbij om leeftijdsverificatie vragen. Als dat gebeurt, kun je Firebase niet gebruiken; dan is lokale opslag in de browser het enige alternatief zonder account. Elke gedeelde database (Firebase, Supabase, Neon, Turso, MongoDB Atlas) vereist namelijk een account.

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

- Lijstjes staan in Firebase/Firestore, niet in GitHub.
- Instellingen, AI-key, Firebase-config en “vandaag al gelezen” staan in de browser. Wis je browsergegevens, dan moet je die opnieuw invullen; je lijstjes blijven dan gewoon in Firestore.
- Met dezelfde Firebase-login zie je alles terug op een andere telefoon of browser.
- Export: **Instellingen → Download mijn lijstjes (tekst)**.

## Bron

Deze bestanden worden vanuit `ios/Tien`-achtige structuur naar de `docs/`-map van de `tien`-repo gekopieerd. GitHub Pages serveert `docs/` op bovenstaande URL. Er zijn geen secrets in de repo.
