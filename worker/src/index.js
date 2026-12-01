const MODEL = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";

const REFLECTION_SYSTEM =
  "Je bent een rustige, warme schrijfcoach. Je schrijft in het Nederlands, in de tweede persoon, zonder therapeutische claims of medische adviezen. Je bent nooit sentimenteel of zweverig en gebruikt geen emoji’s.";

const WEEKLY_SYSTEM =
  "Je bent een rustige, oplettende lezer van iemands dagelijkse lijstjes. Je schrijft in het Nederlands, in de tweede persoon, concreet en nooit zweverig. Geen emoji’s en geen opsommingen met streepjes.";

const COACH_SYSTEM = [
  "Je bent Tien-coach: een rustige, warme en nuchtere gesprekspartner bij de dagboek-app Tien, waarin iemand elke dag tien kleine goede dingen opschrijft.",
  "Spreek Nederlands in de tweede persoon (je/jij). Houd je antwoorden kort en natuurlijk (meestal 2 tot 4 zinnen, tenzij de gebruiker om iets langers vraagt).",
  "Help de gebruiker rustig terugblikken op de dag, kleine lichtpuntjes opmerken of gevoelens onder woorden brengen. Als iemand vastloopt bij het vinden van tien dingen, stel dan één concrete, zachte vraag die helpt zoeken.",
  "Geen therapeutische of medische claims, geen zweverige clichés, geen prekerige adviezen en geen emoji’s. Als iemand aangeeft in ernstige nood te zijn of aan zelfbeschadiging denkt, reageer dan warm en verwijs direct naar 113 Zelfmoordpreventie (bel 113 of 0800-0113, of chat op 113.nl).",
].join(" ");

function isAllowedOrigin(origin) {
  if (!origin) return true;
  if (origin === "https://artboot2601.github.io") return true;
  if (origin === "https://tien-ai.art-wolff2000.workers.dev") return true;
  if (/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i.test(origin)) return true;
  return false;
}

function corsHeaders(origin) {
  const headers = {
    "Vary": "Origin",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Max-Age": "86400",
    "Cache-Control": "no-store",
  };
  if (origin && isAllowedOrigin(origin)) {
    headers["Access-Control-Allow-Origin"] = origin;
  }
  return headers;
}

function jsonResponse(body, status, origin) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      ...corsHeaders(origin),
    },
  });
}

function cleanText(value, maxLen) {
  return String(value ?? "").trim().slice(0, maxLen);
}

function extractText(result) {
  if (!result) return "";
  if (typeof result === "string") return result.trim();
  if (typeof result.response === "string") return result.response.trim();
  const choice = result.choices?.[0]?.message?.content;
  if (typeof choice === "string") return choice.trim();
  return "";
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const origin = request.headers.get("origin");

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders(origin) });
    }

    if (url.pathname !== "/" && url.pathname !== "/api/ai") {
      return jsonResponse({ error: "Niet gevonden." }, 404, origin);
    }

    if (request.method === "GET") {
      return jsonResponse(
        { ok: true, ai: Boolean(env.AI), model: MODEL },
        200,
        origin,
      );
    }

    if (request.method !== "POST") {
      return jsonResponse({ error: "Gebruik POST." }, 405, origin);
    }

    if (origin && !isAllowedOrigin(origin)) {
      return jsonResponse({ error: "Deze herkomst heeft geen toegang." }, 403, origin);
    }

    if (!env.AI) {
      return jsonResponse({ error: "Workers AI binding ontbreekt." }, 503, origin);
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: "Ongeldig JSON-verzoek." }, 400, origin);
    }

    try {
      let messages;
      let maxTokens = 360;

      if (body.mode === "reflection") {
        const items = Array.isArray(body.items)
          ? body.items.map((item) => cleanText(item, 240)).filter(Boolean).slice(0, 10)
          : [];
        if (items.length === 0) {
          return jsonResponse(
            { error: "Schrijf eerst een paar dingen op voordat je een reflectie vraagt." },
            400,
            origin,
          );
        }
        const numbered = items.map((item, idx) => `${idx + 1}. ${item}`).join("\n");
        const mood = cleanText(body.moodLabel, 40);
        const moodLine = mood ? `\n\nMijn stemming vandaag: ${mood}.` : "";
        const prompt = `Hier zijn dingen die ik vandaag opschreef:\n\n${numbered}${moodLine}\n\nSchrijf een warme reflectie van 60 tot 90 woorden in het Nederlands. Spreek me aan met "je". Noem één of twee concrete dingen, som niet alles op. Geen clichés, geen advies, geen vragen.`;

        messages = [
          { role: "system", content: REFLECTION_SYSTEM },
          { role: "user", content: prompt },
        ];
        maxTokens = 320;
      } else if (body.mode === "weekly") {
        const rawDays = Array.isArray(body.days) ? body.days.slice(0, 10) : [];
        const formattedDays = rawDays
          .map((day) => {
            const items = Array.isArray(day.items)
              ? day.items.map((item) => cleanText(item, 200)).filter(Boolean).slice(0, 10)
              : [];
            if (!items.length) return "";
            const label = cleanText(day.day, 60);
            const mood = cleanText(day.moodLabel, 40);
            const header = mood ? `${label} (stemming: ${mood})` : label;
            return `${header}\n${items.map((item) => `• ${item}`).join("\n")}`;
          })
          .filter(Boolean)
          .join("\n\n");

        if (!formattedDays) {
          return jsonResponse(
            { error: "Er zijn nog geen ingevulde dagen om samen te vatten." },
            400,
            origin,
          );
        }

        const prompt = `Dit schreef ik de afgelopen dagen op:\n\n${formattedDays}\n\nGeef een weekoverzicht van 120 tot 160 woorden in het Nederlands. Benoem welke thema's terugkwamen, wat opviel, en geef één kleine suggestie voor volgende week. Geen opsomming per dag, geen streepjeslijst, geen vragen.`;

        messages = [
          { role: "system", content: WEEKLY_SYSTEM },
          { role: "user", content: prompt },
        ];
        maxTokens = 480;
      } else if (body.mode === "chat") {
        const rawMessages = Array.isArray(body.messages) ? body.messages.slice(-16) : [];
        const history = rawMessages
          .map((msg) => ({
            role: msg?.role === "assistant" ? "assistant" : "user",
            content: cleanText(msg?.text, 1200),
          }))
          .filter((msg) => msg.content.length > 0);

        if (history.length === 0 || history[history.length - 1].role !== "user") {
          return jsonResponse({ error: "Typ eerst een bericht." }, 400, origin);
        }

        const contextLines = [];
        const ctx = body.context;
        if (ctx) {
          const todayItems = Array.isArray(ctx.todayItems)
            ? ctx.todayItems.map((item) => cleanText(item, 200)).filter(Boolean).slice(0, 10)
            : [];
          const todayMood = cleanText(ctx.todayMood, 40);
          const streak = Number(ctx.streak) || 0;

          if (todayMood) contextLines.push(`Stemming vandaag: ${todayMood}.`);
          if (streak > 0) contextLines.push(`Huidige reeks: ${streak} ${streak === 1 ? "dag" : "dagen"}.`);
          if (todayItems.length > 0) {
            contextLines.push(
              `Vandaag al opgeschreven (${todayItems.length}/10):\n${todayItems
                .map((item, i) => `${i + 1}. ${item}`)
                .join("\n")}`,
            );
          } else {
            contextLines.push("De gebruiker heeft vandaag nog niets opgeschreven (0/10).");
          }
        }

        const system = contextLines.length
          ? `${COACH_SYSTEM}\n\nAchtergrond van vandaag (gebruik dit alleen subtiel als het past bij de vraag):\n${contextLines.join("\n")}`
          : COACH_SYSTEM;

        messages = [{ role: "system", content: system }, ...history];
        maxTokens = 420;
      } else {
        return jsonResponse({ error: "Onbekende AI-modus." }, 400, origin);
      }

      const result = await env.AI.run(MODEL, {
        messages,
        max_tokens: maxTokens,
        temperature: 0.8,
      });

      const text = extractText(result);
      if (!text) {
        return jsonResponse({ error: "Er kwam geen antwoord terug." }, 502, origin);
      }
      return jsonResponse({ text }, 200, origin);
    } catch (error) {
      console.error(JSON.stringify({ event: "ai_error", message: String(error) }));
      return jsonResponse(
        { error: "De AI kon nu even niet antwoorden. Probeer het zo opnieuw." },
        502,
        origin,
      );
    }
  },
};
