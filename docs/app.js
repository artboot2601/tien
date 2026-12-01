const $ = (id) => document.getElementById(id);

const BUILTIN_AI_URL = 'https://tien-ai.art-wolff2000.workers.dev/api/ai';

const KEY = {
  entries: 'tien.entries',
  chat: 'tien.chat',
  coachContext: 'tien.coachContext',
  gateEnabled: 'tien.gateEnabled',
  gateStart: 'tien.gateStart',
  gateEnd: 'tien.gateEnd',
  aiProvider: 'tien.aiProvider',
  aiKey: 'tien.aiKey',
  aiModel: 'tien.aiModel',
  celebrated: 'tien.celebrated',
  gateDone: 'tien.gateDone.'
};

const ITEM_COUNT = 10;
const MOOD_EMOJI = ['😔', '😕', '😐', '🙂', '😄'];
const MOOD_LABEL = ['zwaar', 'matig', 'oké', 'goed', 'heel goed'];
const MILESTONES = [3, 7, 14, 30, 50, 100, 200, 365];
const PROMPTS = [
  'Iets kleins dat je liet lachen…',
  'Een moment van rust…',
  'Iemand die je hielp…',
  'Iets lekkers dat je at…',
  'Een plek waar je graag was…',
  'Iets dat je vandaag leerde…',
  'Een geluid of geur die je blij maakte…',
  'Iets dat je zelf goed deed…',
  'Een klein avontuur…',
  'Iets waar je naar uitkijkt…'
];

const STOPWORDS = new Set(`dat die het een en van ik te met voor maar niet zijn er op aan ook als dan nog bij om dit uit naar wel wat zo kan was werd wordt hij zij wij jij je me mijn we had heb heeft hebben waren ben bent is veel meer weer hoe waar wie want dus of in de door toen nu al iets even heel echt super gewoon keer dag vandaag gisteren morgen omdat niets geen kon kunnen moet moest zou haar hem hun ons onze deze mij anders toch eens lekker`.split(' '));

const state = {
  entries: [],
  chat: [],
  tab: 'today',
  fields: [],
  saveTimer: null,
  gateShown: false,
  read: null,
  readTimer: null,
  busyReflection: false,
  busyWeekly: false,
  busyCoach: false
};

// ---------- datumhulp ----------

function keyFromDate(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function todayKey() { return keyFromDate(new Date()); }

function dateFromKey(key) {
  const [y, m, d] = key.split('-').map(Number);
  return new Date(y, m - 1, d);
}

function shiftKey(key, delta) {
  const date = dateFromKey(key);
  date.setDate(date.getDate() + delta);
  return keyFromDate(date);
}

function capitalize(text) {
  return text ? text.charAt(0).toUpperCase() + text.slice(1) : text;
}

function longDate(key) {
  return capitalize(new Intl.DateTimeFormat('nl-NL', {
    weekday: 'long', day: 'numeric', month: 'long'
  }).format(dateFromKey(key)));
}

function relativeDate(key) {
  if (key === todayKey()) return 'Vandaag';
  if (key === shiftKey(todayKey(), -1)) return 'Gisteren';
  return longDate(key);
}

function toast(message) {
  const el = $('toast');
  el.textContent = message;
  el.hidden = false;
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => { el.hidden = true; }, 3500);
}

// ---------- instellingen ----------

function setting(key, fallback) {
  const value = localStorage.getItem(key);
  return value === null ? fallback : value;
}

function gateEnabled() { return setting(KEY.gateEnabled, 'true') === 'true'; }
function gateStart() { return Number(setting(KEY.gateStart, '6')); }
function gateEnd() { return Number(setting(KEY.gateEnd, '12')); }
function coachContextEnabled() { return setting(KEY.coachContext, 'true') === 'true'; }

function inMorningWindow() {
  const hour = new Date().getHours();
  const start = gateStart();
  const end = gateEnd();
  return start <= end ? hour >= start && hour < end : hour >= start || hour < end;
}

function celebratedMilestones() {
  try { return new Set(JSON.parse(setting(KEY.celebrated, '[]'))); }
  catch { return new Set(); }
}

function celebrateMilestone(value) {
  const set = celebratedMilestones();
  set.add(value);
  localStorage.setItem(KEY.celebrated, JSON.stringify([...set]));
}

function sampleEntry() {
  return {
    day: shiftKey(todayKey(), -1),
    items: [
      'De eerste koffie, nog voor iedereen wakker was.',
      'Een appje van een oude vriend.',
      'De zon op de keukentafel.',
      'Een wandeling zonder doel.',
      'Iemand die mijn naam gebruikte.',
      'Een liedje dat precies klopte.',
      'De geur van regen op straat.',
      'Een grapje dat alleen wij snappen.',
      'Even niets hoeven.',
      'Het laatste stukje chocolade.'
    ],
    mood: 4,
    read_at: null,
    reflection: null
  };
}

// ---------- lokale opslag (geen database) ----------

function normalizeRow(row) {
  let items = row.items;
  if (typeof items === 'string') {
    try { items = JSON.parse(items); } catch { items = []; }
  }
  if (!Array.isArray(items)) items = [];
  return {
    day: row.day,
    items: Array.from({ length: ITEM_COUNT }, (_, i) => String(items[i] ?? '')),
    mood: row.mood ?? null,
    read_at: row.read_at ?? null,
    reflection: row.reflection ?? null
  };
}

function hasContent(entry) {
  return Boolean(entry && (entry.mood || entry.read_at || entry.reflection || entry.items.some((item) => item.trim())));
}

function loadEntries() {
  try {
    const raw = localStorage.getItem(KEY.entries);
    const rows = raw ? JSON.parse(raw) : [];
    state.entries = Array.isArray(rows)
      ? rows.filter((row) => row && row.day).map(normalizeRow).sort((a, b) => b.day.localeCompare(a.day))
      : [];
  } catch {
    state.entries = [];
    toast('De opgeslagen lijstjes konden niet worden gelezen.');
  }
}

function persistEntries() {
  try {
    localStorage.setItem(KEY.entries, JSON.stringify(state.entries.filter(hasContent)));
  } catch (error) {
    toast('Opslaan mislukt: ' + error.message);
  }
}

function loadChat() {
  try {
    const raw = localStorage.getItem(KEY.chat);
    const items = raw ? JSON.parse(raw) : [];
    state.chat = Array.isArray(items)
      ? items.filter((msg) => msg && (msg.role === 'user' || msg.role === 'assistant') && typeof msg.text === 'string').slice(-30)
      : [];
  } catch {
    state.chat = [];
  }
}

function persistChat() {
  try {
    localStorage.setItem(KEY.chat, JSON.stringify(state.chat.slice(-30)));
  } catch {
    // negeer opslaglimiet voor chat
  }
}

function entryFor(day) {
  let entry = state.entries.find((item) => item.day === day);
  if (!entry) {
    entry = { day, items: Array(ITEM_COUNT).fill(''), mood: null, read_at: null, reflection: null };
    state.entries.push(entry);
    state.entries.sort((a, b) => b.day.localeCompare(a.day));
  }
  return entry;
}

async function saveEntry(entry) {
  if (!entry) return;
  persistEntries();
}

async function deleteAllData() {
  state.entries = [];
  state.chat = [];
  localStorage.removeItem(KEY.entries);
  localStorage.removeItem(KEY.chat);
}

function initApp() {
  loadEntries();
  loadChat();
  buildFields();
  loadSettings();
  renderAll();
  const initialTab = new URLSearchParams(location.search).get('tab');
  if (['today', 'coach', 'insights', 'archive', 'settings'].includes(initialTab)) {
    switchTab(initialTab);
  }
  maybeGate();
}

function filledCount(entry) {
  return entry ? entry.items.filter((value) => value.trim()).length : 0;
}

// ---------- schrijven ----------

function buildFields() {
  const container = $('today-fields');
  container.innerHTML = '';
  state.fields = [];

  for (let index = 0; index < ITEM_COUNT; index += 1) {
    const row = document.createElement('div');
    row.className = 'field';

    const number = document.createElement('span');
    number.className = 'number';
    number.textContent = String(index + 1);

    const input = document.createElement('textarea');
    input.rows = 1;
    input.placeholder = PROMPTS[index];
    input.setAttribute('aria-label', `Ding ${index + 1}`);
    input.addEventListener('input', () => {
      row.classList.toggle('done', Boolean(input.value.trim()));
      scheduleSave();
    });

    row.append(number, input);
    container.append(row);
    state.fields.push({ row, input });
  }
}

function scheduleSave() {
  clearTimeout(state.saveTimer);
  state.saveTimer = setTimeout(async () => {
    const entry = entryFor(todayKey());
    const wasComplete = filledCount(entry) === ITEM_COUNT;
    entry.items = state.fields.map((field) => field.input.value);
    await saveEntry(entry);
    updateTodayHeader();
    updateProgress();
    renderReflection();
    if (!wasComplete && filledCount(entry) === ITEM_COUNT) checkCelebration();
  }, 400);
}

function updateTodayHeader() {
  $('today-date').textContent = longDate(todayKey());
  const complete = filledCount(entryFor(todayKey())) === ITEM_COUNT;
  $('today-title').textContent = complete ? 'Mooi, je lijst is vol.' : 'Wat maakte vandaag goed?';
  $('today-footer').textContent = gateEnabled()
    ? `Morgenochtend tussen ${String(gateStart()).padStart(2, '0')}:00 en ${String(gateEnd()).padStart(2, '0')}:00 lees je dit terug.`
    : '';
}

function updateProgress() {
  const entry = entryFor(todayKey());
  const count = filledCount(entry);
  const pct = Math.round((count / ITEM_COUNT) * 100);
  const stats = computeStats();
  const hour = new Date().getHours();
  const doneToday = count === ITEM_COUNT;
  const urgent = !doneToday && stats.streak > 0 && hour >= 19;

  const banner = $('streak-banner');
  let mode = 'fresh';
  let emoji = '🌱';
  let status = 'Start vandaag je reeks! Vul 10 kleine dingen in.';

  if (doneToday) {
    mode = 'done';
    emoji = '🔥';
    status = '✓ Vandaag is binnen! Morgenochtend lees je dit terug.';
  } else if (urgent) {
    mode = 'urgent';
    emoji = '🔥';
    status = `⏰ Red je reeks van ${stats.streak} ${stats.streak === 1 ? 'dag' : 'dagen'}!`;
  } else if (count > 0) {
    mode = 'progress';
    emoji = '🔥';
    status = `Nog ${ITEM_COUNT - count} ${ITEM_COUNT - count === 1 ? 'ding' : 'dingen'} te gaan vandaag`;
  } else if (stats.streak > 0) {
    mode = 'alive';
    emoji = '🔥';
    status = 'Houd je reeks levend — ook kleine dingen tellen.';
  }

  banner.className = `card streak-banner ${mode}`;
  $('banner-emoji').textContent = emoji;
  $('banner-streak-num').textContent = String(stats.streak);
  $('banner-streak-unit').textContent = stats.streak === 1 ? 'dag op rij' : 'dagen op rij';
  $('banner-status').textContent = status;
  $('progress-count').textContent = String(count);
  $('streak-bar-fill').style.width = `${pct}%`;

  const strip = $('today-week-strip');
  strip.innerHTML = '';
  for (let offset = 6; offset >= 0; offset -= 1) {
    const day = shiftKey(todayKey(), -offset);
    const dayEntry = state.entries.find((item) => item.day === day);
    const dayCount = filledCount(dayEntry);
    const isToday = offset === 0;

    const col = document.createElement('div');
    col.className = 'today-week-day';

    const label = document.createElement('small');
    label.textContent = new Intl.DateTimeFormat('nl-NL', { weekday: 'short' }).format(dateFromKey(day)).slice(0, 2);

    const dot = document.createElement('div');
    let cls = 'today-week-dot';
    if (dayCount === ITEM_COUNT) cls += ' full';
    else if (dayCount > 0) cls += ' partial';
    if (isToday) cls += ' is-today';
    dot.className = cls;
    dot.textContent = dayCount === ITEM_COUNT ? '✓' : (dayCount > 0 ? String(dayCount) : '');

    col.append(label, dot);
    strip.append(col);
  }
}

function renderMood() {
  const container = $('mood-buttons');
  container.innerHTML = '';
  const current = entryFor(todayKey()).mood;

  MOOD_EMOJI.forEach((emoji, index) => {
    const value = index + 1;
    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = emoji;
    button.title = MOOD_LABEL[index];
    button.className = current === value ? 'selected' : '';
    button.addEventListener('click', async () => {
      const entry = entryFor(todayKey());
      entry.mood = entry.mood === value ? null : value;
      await saveEntry(entry);
      renderMood();
      if (state.tab === 'insights') renderInsights();
    });
    container.append(button);
  });

  $('mood-label').textContent = current ? MOOD_LABEL[current - 1] : '';
}

function renderReflection() {
  const entry = entryFor(todayKey());
  const count = filledCount(entry);
  const card = $('today-reflection');
  const cta = $('today-coach-cta');
  const showReflection = count >= 3 || Boolean(entry.reflection);
  card.hidden = !showReflection;
  cta.hidden = showReflection;

  $('reflection-text').textContent = entry.reflection || (
    count === ITEM_COUNT
      ? 'Je lijst van vandaag is compleet. Laat de AI een kort, warm woord terugschrijven.'
      : `Je hebt al ${count} dingen opgeschreven. Je kunt nu al een korte AI-reflectie vragen of eerst verder schrijven.`
  );
  $('reflection-text').classList.toggle('muted', !entry.reflection);
  $('reflection-button').hidden = false;
  $('reflection-button').textContent = entry.reflection ? 'Nieuwe reflectie' : 'Schrijf iets terug';
}

function renderToday() {
  const entry = entryFor(todayKey());
  state.fields.forEach((field, index) => {
    if (document.activeElement !== field.input) field.input.value = entry.items[index] || '';
    field.row.classList.toggle('done', Boolean((entry.items[index] || '').trim()));
  });
  updateTodayHeader();
  updateProgress();
  renderMood();
  renderReflection();
}

// ---------- statistieken ----------

function completeDaySet() {
  return new Set(state.entries.filter((entry) => filledCount(entry) === ITEM_COUNT).map((entry) => entry.day));
}

function computeStats() {
  const complete = completeDaySet();
  let streak = 0;
  let cursor = todayKey();

  if (!complete.has(cursor)) cursor = shiftKey(cursor, -1);
  while (complete.has(cursor)) {
    streak += 1;
    cursor = shiftKey(cursor, -1);
  }

  const sorted = [...complete].sort();
  let best = 0;
  let run = 0;
  let previous = null;
  for (const day of sorted) {
    run = previous && shiftKey(previous, 1) === day ? run + 1 : 1;
    best = Math.max(best, run);
    previous = day;
  }

  const moods = state.entries.filter((entry) => entry.mood && entry.mood >= 1).map((entry) => entry.mood);
  const average = moods.length ? moods.reduce((a, b) => a + b, 0) / moods.length : null;

  return { streak, best, completed: complete.size, average };
}

function checkCelebration() {
  const stats = computeStats();
  const today = todayKey();
  if (localStorage.getItem('tien.celebratedDay') === today) return;
  localStorage.setItem('tien.celebratedDay', today);

  const milestone = MILESTONES.find((value) => value === stats.streak && !celebratedMilestones().has(value));
  if (milestone) celebrateMilestone(milestone);

  $('celebrate-number').textContent = String(stats.streak);
  $('celebrate-title').textContent = milestone ? `${milestone} dagen!` : (stats.streak > 1 ? `${stats.streak} dagen op rij` : 'Vandaag is vol');
  $('celebrate-note').textContent = milestone
    ? milestoneText(milestone)
    : 'Tien kleine dingen. Morgen lees je ze terug.';
  makeConfetti();
  $('celebration').hidden = false;
}

function milestoneText(value) {
  const messages = {
    3: 'Drie dagen. Het begin is er.',
    7: 'Een volle week. Je doet het echt.',
    14: 'Twee weken. Dit wordt een gewoonte.',
    30: 'Een maand. Kijk eens hoeveel je hebt.',
    50: 'Vijftig dagen. Wat een verzameling.',
    100: 'Honderd dagen. Dat is niet niks.',
    200: 'Tweehonderd. Wat een lijst.',
    365: 'Een heel jaar. Dit is van jou.'
  };
  return messages[value] || 'Weer een dag erbij.';
}

function makeConfetti() {
  const container = $('confetti');
  container.innerHTML = '';
  const colors = ['#e86b3d', '#f2b134', '#67b79d', '#d9798a', '#6f8fd6'];
  for (let index = 0; index < 60; index += 1) {
    const piece = document.createElement('i');
    piece.style.left = `${Math.random() * 100}%`;
    piece.style.background = colors[index % colors.length];
    piece.style.animationDelay = `${Math.random() * 0.7}s`;
    piece.style.animationDuration = `${2 + Math.random() * 1.2}s`;
    container.append(piece);
  }
}

function recentWeekEntries() {
  return state.entries
    .filter((entry) => entry.day >= shiftKey(todayKey(), -7) && filledCount(entry) > 0)
    .sort((a, b) => a.day.localeCompare(b.day));
}

function renderInsights() {
  const stats = computeStats();
  $('insight-streak').textContent = stats.streak ? `${stats.streak} ${stats.streak === 1 ? 'dag' : 'dagen'}` : 'Nog geen reeks';
  $('insight-streak-note').textContent = `Beste reeks: ${stats.best} dagen · ${stats.completed} volle dagen`;

  const strip = $('week-strip');
  strip.innerHTML = '';
  for (let offset = 6; offset >= 0; offset -= 1) {
    const day = shiftKey(todayKey(), -offset);
    const entry = state.entries.find((item) => item.day === day);
    const count = filledCount(entry);
    const dot = document.createElement('div');
    dot.className = `week-dot${count === ITEM_COUNT ? ' full' : ''}`;
    dot.textContent = count === ITEM_COUNT ? '✓' : (entry && entry.mood ? MOOD_EMOJI[entry.mood - 1] : String(count));

    const wrapper = document.createElement('div');
    wrapper.className = 'week-day';
    const label = document.createElement('small');
    label.textContent = new Intl.DateTimeFormat('nl-NL', { weekday: 'short' }).format(dateFromKey(day)).slice(0, 2);
    wrapper.append(label, dot);
    strip.append(wrapper);
  }

  $('mood-average').textContent = stats.average ? `gem. ${stats.average.toFixed(1)}` : '';
  $('mood-chart').innerHTML = moodChart();

  const words = topWords();
  const chips = $('top-words');
  chips.innerHTML = '';
  if (!words.length) {
    const empty = document.createElement('span');
    empty.textContent = 'Nog te weinig woorden.';
    chips.append(empty);
  }
  words.forEach(([word, count]) => {
    const chip = document.createElement('span');
    chip.textContent = `${word} · ${count}`;
    chips.append(chip);
  });

  const reached = celebratedMilestones();
  const milestones = $('milestones');
  milestones.innerHTML = '';
  MILESTONES.forEach((value) => {
    const cell = document.createElement('div');
    cell.className = stats.best >= value || reached.has(value) ? 'reached' : '';
    cell.innerHTML = `<span>${stats.best >= value || reached.has(value) ? '🏅' : '○'}</span>${value}`;
    milestones.append(cell);
  });

  const hasRecent = recentWeekEntries().length > 0;
  $('weekly-button').hidden = false;
  $('weekly-button').disabled = !hasRecent || state.busyWeekly;
  if (!$('weekly-text').dataset.generated) {
    $('weekly-text').textContent = hasRecent
      ? 'Laat de AI je afgelopen dagen rustig samenvatten en terugkerende thema’s benoemen.'
      : 'Schrijf eerst minstens één dag op. Daarna kan de AI je week samenvatten.';
    $('weekly-text').classList.add('muted');
  }
}

function topWords() {
  const counts = new Map();
  const from = shiftKey(todayKey(), -30);
  for (const entry of state.entries) {
    if (entry.day < from) continue;
    for (const item of entry.items) {
      for (const raw of item.toLowerCase().split(/[^a-zA-ZÀ-ÿ]+/)) {
        const word = raw.trim();
        if (word.length < 3 || STOPWORDS.has(word)) continue;
        counts.set(word, (counts.get(word) || 0) + 1);
      }
    }
  }
  return [...counts.entries()]
    .filter(([, count]) => count >= 2)
    .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    .slice(0, 12);
}

function moodChart() {
  const points = state.entries
    .filter((entry) => entry.mood >= 1 && entry.day >= shiftKey(todayKey(), -30))
    .sort((a, b) => a.day.localeCompare(b.day));

  if (points.length < 2) return '<p class="fine">Kies elke dag hoe je je voelt. Na een paar dagen zie je hier je lijn.</p>';

  const width = 600;
  const height = 170;
  const coords = points.map((entry, index) => {
    const x = (index / Math.max(points.length - 1, 1)) * (width - 24) + 12;
    const y = height - 16 - ((entry.mood - 1) / 4) * (height - 32);
    return `${x.toFixed(1)},${y.toFixed(1)}`;
  });

  const circles = coords.map((coord) => {
    const [x, y] = coord.split(',');
    return `<circle cx="${x}" cy="${y}" r="4" fill="#e86b3d"></circle>`;
  }).join('');

  return `<svg viewBox="0 0 ${width} ${height}" role="img" aria-label="Stemming over de afgelopen dagen">
    <line x1="12" y1="16" x2="${width - 12}" y2="16" stroke="#eee6ee"></line>
    <line x1="12" y1="${height - 16}" x2="${width - 12}" y2="${height - 16}" stroke="#eee6ee"></line>
    <polyline points="${coords.join(' ')}" fill="none" stroke="#e86b3d" stroke-width="3" stroke-linejoin="round"></polyline>
    ${circles}
  </svg>`;
}

// ---------- archief en lezen ----------

function renderArchive() {
  const list = $('archive-list');
  list.innerHTML = '';
  const entries = state.entries.filter((entry) => filledCount(entry) > 0);

  if (!entries.length) {
    const card = document.createElement('div');
    card.className = 'card muted';
    card.textContent = 'Nog niets om te lezen. Schrijf vandaag je eerste tien dingen op.';
    list.append(card);
    return;
  }

  entries.forEach((entry) => {
    const button = document.createElement('button');
    button.className = 'card archive-row';

    const date = document.createElement('div');
    date.className = 'date';
    const day = document.createElement('strong');
    day.textContent = String(dateFromKey(entry.day).getDate());
    const month = document.createElement('small');
    month.textContent = new Intl.DateTimeFormat('nl-NL', { month: 'short' }).format(dateFromKey(entry.day));
    date.append(day, month);

    const body = document.createElement('div');
    const title = document.createElement('strong');
    title.textContent = relativeDate(entry.day);
    const first = document.createElement('small');
    first.textContent = entry.items.find((item) => item.trim()) || 'Nog leeg';
    const status = document.createElement('small');
    status.textContent = entry.read_at ? 'Gelezen' : `${filledCount(entry)} van 10`;
    body.append(title, first, status);

    button.append(date, body);
    button.addEventListener('click', () => openRead(entry, 'archive'));
    list.append(button);
  });
}

function openRead(entry, mode) {
  clearTimeout(state.readTimer);
  state.gateShown = mode === 'gate';
  state.read = { entry, mode, index: 0, canAdvance: false };

  $('read-kicker').textContent = mode === 'gate' ? 'Goedemorgen' : 'Teruglezen';
  $('read-date').textContent = relativeDate(entry.day);
  $('read-close').hidden = mode === 'gate';
  $('read-footnote').textContent = mode === 'gate' ? 'Dit is je eigen lijst. Je hoeft niets te doen, alleen lezen.' : '';
  $('read-overlay').hidden = false;
  renderRead();
}

function renderRead() {
  const read = state.read;
  if (!read) return;
  const items = read.entry.items.filter((item) => item.trim());
  if (!items.length) return;

  $('read-counter').textContent = `${read.index + 1} / ${items.length}`;
  $('read-text').textContent = items[read.index];
  $('read-hint').hidden = read.canAdvance;
  $('read-bar').style.width = `${((read.index + 1) / items.length) * 100}%`;

  const last = read.index === items.length - 1;
  $('read-next').textContent = last ? (read.mode === 'gate' ? 'Ik heb het gelezen' : 'Klaar') : 'Volgende';
  $('read-next').disabled = !read.canAdvance;

  clearTimeout(state.readTimer);
  state.readTimer = setTimeout(() => {
    if (!state.read) return;
    state.read.canAdvance = true;
    $('read-hint').hidden = true;
    $('read-next').disabled = false;
  }, 1600);
}

async function closeRead(finished) {
  const read = state.read;
  clearTimeout(state.readTimer);
  state.read = null;
  state.gateShown = false;
  $('read-overlay').hidden = true;

  if (finished && read && read.mode === 'gate') {
    const entry = state.entries.find((item) => item.day === read.entry.day) || read.entry;
    entry.read_at = new Date().toISOString();
    await saveEntry(entry);
    localStorage.setItem(KEY.gateDone + todayKey(), '1');
    renderArchive();
  }
}

function maybeGate() {
  if (state.gateShown || !gateEnabled() || !inMorningWindow()) return;
  if (localStorage.getItem(KEY.gateDone + todayKey())) return;
  const candidate = state.entries.find((entry) => entry.day < todayKey() && !entry.read_at && filledCount(entry) > 0);
  if (candidate) openRead(candidate, 'gate');
}

// ---------- AI (ingebouwd + optioneel eigen key) ----------

const AI_PROVIDERS = {
  builtin: {
    label: 'Ingebouwde AI',
    keyLabel: '',
    help: 'Standaard ingeschakeld. Werkt direct zonder account of eigen API-key.',
    models: []
  },
  groq: {
    label: 'Groq',
    keyLabel: 'Groq API-key',
    help: 'Gratis key via <a href="https://console.groq.com/keys" target="_blank" rel="noopener">console.groq.com/keys</a>. De key blijft alleen in deze browser.',
    models: [
      { value: 'llama-3.3-70b-versatile', label: 'Llama 3.3 70B' },
      { value: 'llama-3.1-8b-instant', label: 'Llama 3.1 8B (snel)' }
    ]
  },
  gemini: {
    label: 'Google Gemini',
    keyLabel: 'Gemini API-key',
    help: 'Key via <a href="https://aistudio.google.com/app/apikey" target="_blank" rel="noopener">Google AI Studio</a>. De key blijft alleen in deze browser.',
    models: [
      { value: 'gemini-2.5-flash', label: 'Gemini 2.5 Flash' },
      { value: 'gemini-2.5-flash-lite', label: 'Gemini 2.5 Flash Lite' }
    ]
  }
};

const REFLECTION_SYSTEM = 'Je bent een rustige, warme schrijfcoach. Je schrijft in het Nederlands, in de tweede persoon, zonder therapeutische claims of medische adviezen. Je bent nooit sentimenteel of zweverig en gebruikt geen emoji’s.';
const WEEKLY_SYSTEM = 'Je bent een rustige, oplettende lezer van iemands dagelijkse lijstjes. Je schrijft in het Nederlands, in de tweede persoon, concreet en nooit zweverig. Geen emoji’s en geen opsommingen met streepjes.';
const COACH_SYSTEM = 'Je bent Tien-coach: een rustige, warme en nuchtere gesprekspartner bij de dagboek-app Tien. Spreek Nederlands met "je". Houd antwoorden kort en natuurlijk (2 tot 4 zinnen). Help rustig terugblikken of kleine goede dingen vinden. Geen therapeutische claims, geen clichés, geen emoji’s.';

function aiProvider() {
  const stored = localStorage.getItem(KEY.aiProvider);
  if (stored === 'builtin') return 'builtin';
  if ((stored === 'groq' || stored === 'gemini') && localStorage.getItem(KEY.aiKey)) return stored;
  return 'builtin';
}

function aiConfig() {
  const provider = aiProvider();
  const models = AI_PROVIDERS[provider].models;
  const storedModel = localStorage.getItem(KEY.aiModel);
  const model = models.length
    ? (models.some((item) => item.value === storedModel) ? storedModel : models[0].value)
    : '';
  return {
    provider,
    key: localStorage.getItem(KEY.aiKey) || '',
    model
  };
}

function renderAISettings() {
  const stored = localStorage.getItem(KEY.aiProvider);
  const selected = stored === 'groq' || stored === 'gemini' ? stored : 'builtin';
  const config = AI_PROVIDERS[selected];

  $('ai-provider').value = selected;
  $('ai-custom-fields').hidden = selected === 'builtin';
  $('ai-help').innerHTML = config.help;

  if (selected !== 'builtin') {
    $('ai-key-label').textContent = config.keyLabel;
    $('ai-key').placeholder = `Plak hier je ${config.label}-key`;
    const select = $('ai-model');
    select.innerHTML = '';
    config.models.forEach((item) => {
      const option = document.createElement('option');
      option.value = item.value;
      option.textContent = item.label;
      select.append(option);
    });
    select.value = aiConfig().model || config.models[0].value;
  }

  const activeProvider = aiProvider();
  $('ai-mode-badge').textContent = activeProvider === 'builtin'
    ? 'Direct actief'
    : `Eigen ${AI_PROVIDERS[activeProvider].label}`;
  $('ai-summary').textContent = activeProvider === 'builtin'
    ? 'Je hoeft niets in te stellen: de AI-coach, dagelijkse reflectie en weekoverzicht werken direct zonder API-key.'
    : `Je gebruikt nu je eigen ${AI_PROVIDERS[activeProvider].label}-key uit deze browser.`;
}

async function callBuiltinAI(payload) {
  let response;
  try {
    response = await fetch(BUILTIN_AI_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    });
  } catch {
    throw new Error('Geen verbinding met de AI. Controleer je internet en probeer opnieuw.');
  }

  const json = await response.json().catch(() => ({}));
  if (response.status === 429) {
    throw new Error(json.error || 'De AI heeft het even druk. Probeer het over een minuutje opnieuw.');
  }
  if (!response.ok) {
    throw new Error(json.error || `Er ging iets mis (${response.status}).`);
  }

  const text = String(json.text || '').trim();
  if (!text) throw new Error('Er kwam geen antwoord terug.');
  return text;
}

async function callGroq(config, system, messages, maxTokens) {
  const response = await fetch('https://api.groq.com/openai/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${config.key}`
    },
    body: JSON.stringify({
      model: config.model,
      messages: [{ role: 'system', content: system }, ...messages],
      temperature: 0.85,
      top_p: 0.95,
      max_tokens: maxTokens
    })
  });

  if (response.status === 429) throw new Error('De limiet van Groq is even bereikt. Probeer het later opnieuw.');
  if (response.status === 401 || response.status === 403) throw new Error('De Groq API-key werkt niet. Controleer hem in Instellingen.');
  if (!response.ok) throw new Error(`Er ging iets mis (${response.status}).`);

  const json = await response.json();
  const text = (json.choices?.[0]?.message?.content || '').trim();
  if (!text) throw new Error('Er kwam geen antwoord terug.');
  return text;
}

async function callGemini(config, system, messages, maxTokens) {
  const generation = { temperature: 0.85, topP: 0.95, maxOutputTokens: maxTokens };
  if (config.model.includes('2.5')) generation.thinkingConfig = { thinkingBudget: 0 };

  const contents = messages.map((msg) => ({
    role: msg.role === 'assistant' ? 'model' : 'user',
    parts: [{ text: msg.content }]
  }));

  const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${config.model}:generateContent`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-goog-api-key': config.key },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: system }] },
      contents,
      generationConfig: generation
    })
  });

  if (response.status === 429) throw new Error('De Gemini-limiet is even bereikt. Probeer het later opnieuw.');
  if (response.status === 400 || response.status === 403) throw new Error('De Gemini API-key werkt niet. Controleer hem in Instellingen.');
  if (!response.ok) throw new Error(`Er ging iets mis (${response.status}).`);

  const json = await response.json();
  const text = (json.candidates || [])
    .flatMap((candidate) => (candidate.content?.parts || []).map((part) => part.text || ''))
    .join('')
    .trim();
  if (!text) throw new Error('Er kwam geen antwoord terug.');
  return text;
}

async function requestReflection(entry) {
  const config = aiConfig();
  const cleanItems = entry.items.map((item) => item.trim()).filter(Boolean);
  const moodLabel = entry.mood ? MOOD_LABEL[entry.mood - 1] : '';

  if (config.provider === 'builtin') {
    return callBuiltinAI({ mode: 'reflection', items: cleanItems, moodLabel });
  }

  const numbered = cleanItems.map((item, idx) => `${idx + 1}. ${item}`).join('\n');
  const moodLine = moodLabel ? `\n\nMijn stemming vandaag: ${moodLabel}.` : '';
  const prompt = `Hier zijn dingen die ik vandaag opschreef:\n\n${numbered}${moodLine}\n\nSchrijf een warme reflectie van 60 tot 90 woorden in het Nederlands. Spreek me aan met "je". Noem één of twee concrete dingen, som niet alles op. Geen clichés, geen advies, geen vragen.`;
  const messages = [{ role: 'user', content: prompt }];
  return config.provider === 'gemini'
    ? callGemini(config, REFLECTION_SYSTEM, messages, 350)
    : callGroq(config, REFLECTION_SYSTEM, messages, 350);
}

async function requestWeekly(recent) {
  const config = aiConfig();
  const daysPayload = recent.map((entry) => ({
    day: longDate(entry.day),
    moodLabel: entry.mood ? MOOD_LABEL[entry.mood - 1] : '',
    items: entry.items.map((item) => item.trim()).filter(Boolean)
  }));

  if (config.provider === 'builtin') {
    return callBuiltinAI({ mode: 'weekly', days: daysPayload });
  }

  const daysText = daysPayload.map((day) => {
    const header = day.moodLabel ? `${day.day} (stemming: ${day.moodLabel})` : day.day;
    return `${header}\n${day.items.map((item) => `• ${item}`).join('\n')}`;
  }).join('\n\n');

  const prompt = `Dit schreef ik de afgelopen dagen op:\n\n${daysText}\n\nGeef een weekoverzicht van 120 tot 160 woorden in het Nederlands. Benoem welke thema's terugkwamen, wat opviel, en geef één kleine suggestie voor volgende week. Geen opsomming per dag, geen streepjeslijst, geen vragen.`;
  const messages = [{ role: 'user', content: prompt }];
  return config.provider === 'gemini'
    ? callGemini(config, WEEKLY_SYSTEM, messages, 500)
    : callGroq(config, WEEKLY_SYSTEM, messages, 500);
}

function buildCoachContext() {
  if (!coachContextEnabled()) return null;
  const entry = entryFor(todayKey());
  const stats = computeStats();
  return {
    todayItems: entry.items.map((item) => item.trim()).filter(Boolean),
    todayMood: entry.mood ? MOOD_LABEL[entry.mood - 1] : '',
    streak: stats.streak
  };
}

async function requestCoachReply(messages) {
  const config = aiConfig();
  const context = buildCoachContext();

  if (config.provider === 'builtin') {
    return callBuiltinAI({ mode: 'chat', messages, context });
  }

  let system = COACH_SYSTEM;
  if (context) {
    const lines = [];
    if (context.todayMood) lines.push(`Stemming vandaag: ${context.todayMood}.`);
    if (context.streak > 0) lines.push(`Reeks: ${context.streak} dagen.`);
    if (context.todayItems.length) {
      lines.push(`Vandaag opgeschreven:\n${context.todayItems.map((item, i) => `${i + 1}. ${item}`).join('\n')}`);
    }
    if (lines.length) system += `\n\nContext van vandaag:\n${lines.join('\n')}`;
  }

  const mapped = messages.slice(-16).map((msg) => ({ role: msg.role, content: msg.text }));
  return config.provider === 'gemini'
    ? callGemini(config, system, mapped, 420)
    : callGroq(config, system, mapped, 420);
}

async function generateReflection() {
  if (state.busyReflection) return;
  const entry = entryFor(todayKey());
  if (filledCount(entry) === 0) return;

  state.busyReflection = true;
  $('reflection-busy').hidden = false;
  $('reflection-error').hidden = true;
  $('reflection-button').disabled = true;

  try {
    const text = await requestReflection(entry);
    entry.reflection = text;
    await saveEntry(entry);
    $('reflection-text').textContent = text;
    $('reflection-text').classList.remove('muted');
    $('reflection-button').textContent = 'Nieuwe reflectie';
  } catch (error) {
    $('reflection-error').textContent = error.message;
    $('reflection-error').hidden = false;
  } finally {
    state.busyReflection = false;
    $('reflection-busy').hidden = true;
    $('reflection-button').disabled = false;
  }
}

async function generateWeekly() {
  if (state.busyWeekly) return;
  const recent = recentWeekEntries();
  if (!recent.length) return;

  state.busyWeekly = true;
  $('weekly-busy').hidden = false;
  $('weekly-error').hidden = true;
  $('weekly-button').disabled = true;

  try {
    const text = await requestWeekly(recent);
    $('weekly-text').textContent = text;
    $('weekly-text').dataset.generated = '1';
    $('weekly-text').classList.remove('muted');
    $('weekly-button').textContent = 'Nieuw weekoverzicht';
  } catch (error) {
    $('weekly-error').textContent = error.message;
    $('weekly-error').hidden = false;
  } finally {
    state.busyWeekly = false;
    $('weekly-busy').hidden = true;
    $('weekly-button').disabled = false;
  }
}

// ---------- AI-coach chat ----------

function renderCoach() {
  $('coach-context').checked = coachContextEnabled();
  const list = $('coach-messages');
  list.innerHTML = '';

  if (state.chat.length === 0) {
    const welcome = document.createElement('div');
    welcome.className = 'msg assistant welcome';
    const count = filledCount(entryFor(todayKey()));
    welcome.textContent = count > 0
      ? `Hoi! Ik zie dat je vandaag al ${count} ${count === 1 ? 'ding hebt' : 'dingen hebt'} opgeschreven. Waar wil je het even over hebben?`
      : 'Hoi! Vertel gerust hoe je dag ging. Als je moeite hebt om kleine goede dingen te vinden, help ik je rustig op weg.';
    list.append(welcome);
  } else {
    state.chat.forEach((msg) => {
      const bubble = document.createElement('div');
      bubble.className = `msg ${msg.role}`;
      bubble.textContent = msg.text;
      list.append(bubble);
    });
  }

  $('coach-starters').hidden = state.chat.length > 0;
  $('coach-reset').hidden = state.chat.length === 0;
  list.scrollTop = list.scrollHeight;
}

async function sendCoachMessage(rawText) {
  const text = String(rawText ?? '').trim();
  if (!text || state.busyCoach) return;

  state.chat.push({ role: 'user', text });
  persistChat();
  renderCoach();

  $('coach-input').value = '';
  $('coach-error').hidden = true;
  state.busyCoach = true;
  $('coach-busy').hidden = false;
  $('coach-send').disabled = true;

  try {
    const reply = await requestCoachReply(state.chat);
    state.chat.push({ role: 'assistant', text: reply });
    persistChat();
    renderCoach();
  } catch (error) {
    state.chat.pop();
    persistChat();
    renderCoach();
    $('coach-input').value = text;
    $('coach-error').textContent = error.message;
    $('coach-error').hidden = false;
  } finally {
    state.busyCoach = false;
    $('coach-busy').hidden = true;
    $('coach-send').disabled = false;
  }
}

// ---------- instellingen ----------

function loadSettings() {
  $('gate-enabled').checked = gateEnabled();
  $('gate-start').value = gateStart();
  $('gate-end').value = gateEnd();
  renderAISettings();
  $('ai-key').value = localStorage.getItem(KEY.aiKey) || '';
  $('data-count').textContent = `${state.entries.filter(hasContent).length} dagen opgeslagen · ${computeStats().completed} volle dagen · ${state.chat.length} chatberichten`;
}

function exportText() {
  const lines = ['# Tien', ''];
  state.entries
    .filter((entry) => filledCount(entry) > 0)
    .sort((a, b) => b.day.localeCompare(a.day))
    .forEach((entry) => {
      lines.push(`## ${longDate(entry.day)}`);
      if (entry.mood) lines.push(`*Stemming: ${MOOD_LABEL[entry.mood - 1]} ${MOOD_EMOJI[entry.mood - 1]}*`, '');
      entry.items.filter((item) => item.trim()).forEach((item, index) => lines.push(`${index + 1}. ${item}`));
      lines.push('');
      if (entry.reflection) lines.push(`> ${entry.reflection}`, '');
    });
  return lines.join('\n');
}

function downloadText() {
  const blob = new Blob([exportText()], { type: 'text/plain;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = `tien-${todayKey()}.txt`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

function switchTab(tab) {
  state.tab = tab;
  ['today', 'coach', 'insights', 'archive', 'settings'].forEach((name) => {
    $(`view-${name}`).hidden = name !== tab;
  });
  document.querySelectorAll('.tabbar button').forEach((button) => {
    button.classList.toggle('active', button.dataset.tab === tab);
  });
  if (tab === 'coach') renderCoach();
  if (tab === 'insights') renderInsights();
  if (tab === 'archive') renderArchive();
  if (tab === 'settings') loadSettings();
  if (tab === 'today') renderToday();
  window.scrollTo({ top: 0 });
}

function renderAll() {
  renderToday();
  renderCoach();
  renderArchive();
  renderInsights();
  loadSettings();
}

// ---------- events ----------

document.querySelectorAll('.tabbar button').forEach((button) => {
  button.addEventListener('click', () => switchTab(button.dataset.tab));
});

$('today-open-coach').addEventListener('click', () => switchTab('coach'));
$('today-cta-coach-btn').addEventListener('click', () => switchTab('coach'));

$('coach-context').addEventListener('change', (event) => {
  localStorage.setItem(KEY.coachContext, String(event.target.checked));
});

$('coach-reset').addEventListener('click', () => {
  if (!state.chat.length) return;
  state.chat = [];
  persistChat();
  $('coach-error').hidden = true;
  renderCoach();
  toast('Nieuw gesprek gestart.');
});

document.querySelectorAll('.coach-chip').forEach((chip) => {
  chip.addEventListener('click', () => sendCoachMessage(chip.dataset.prompt));
});

$('coach-form').addEventListener('submit', (event) => {
  event.preventDefault();
  sendCoachMessage($('coach-input').value);
});

$('coach-input').addEventListener('keydown', (event) => {
  if (event.key === 'Enter' && !event.shiftKey) {
    event.preventDefault();
    sendCoachMessage($('coach-input').value);
  }
});

$('gate-enabled').addEventListener('change', (event) => {
  localStorage.setItem(KEY.gateEnabled, String(event.target.checked));
});
$('gate-start').addEventListener('change', (event) => {
  localStorage.setItem(KEY.gateStart, String(Math.min(23, Math.max(0, Number(event.target.value) || 6))));
});
$('gate-end').addEventListener('change', (event) => {
  localStorage.setItem(KEY.gateEnd, String(Math.min(24, Math.max(1, Number(event.target.value) || 12))));
});
$('gate-preview').addEventListener('click', () => openRead(sampleEntry(), 'preview'));

$('ai-provider').addEventListener('change', (event) => {
  localStorage.setItem(KEY.aiProvider, event.target.value);
  localStorage.removeItem(KEY.aiModel);
  renderAISettings();
});
$('ai-key').addEventListener('change', (event) => {
  localStorage.setItem(KEY.aiKey, event.target.value.trim());
  renderAISettings();
});
$('ai-model').addEventListener('change', (event) => {
  localStorage.setItem(KEY.aiModel, event.target.value);
});

function weekFlags() {
  const flags = [];
  for (let offset = 6; offset >= 0; offset -= 1) {
    const day = shiftKey(todayKey(), -offset);
    const entry = state.entries.find((item) => item.day === day);
    const count = filledCount(entry);
    flags.push(count === ITEM_COUNT ? 2 : (count > 0 ? 1 : 0));
  }
  return flags;
}

function syncStreakWidget() {
  const stats = computeStats();
  const count = filledCount(entryFor(todayKey()));
  const params = new URLSearchParams({
    scriptName: 'Tien',
    streak: String(stats.streak),
    best: String(stats.best),
    count: String(count),
    day: todayKey(),
    week: weekFlags().join(',')
  });
  location.href = `scriptable:///run?${params.toString()}`;
}

function scriptableWidgetCode() {
  const baseUrl = `${location.origin}${location.pathname}`;
  const stats = computeStats();
  const count = filledCount(entryFor(todayKey()));
  const initialData = JSON.stringify({
    streak: stats.streak,
    best: stats.best,
    count,
    day: todayKey(),
    week: weekFlags()
  });

  return `// Tien — Duolingo-stijl streak-widget voor iPhone (gratis Scriptable-app)
// Sla dit script op met exact de naam: Tien
const URL_APP = "${baseUrl}";
const fm = FileManager.local();
const DATA_PATH = fm.joinPath(fm.documentsDirectory(), "tien-streak.json");

function pad(n) { return String(n).padStart(2, "0"); }
function keyFromDate(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()); }
function dateFromKey(k) { const p = k.split("-").map(Number); return new Date(p[0], p[1] - 1, p[2]); }
function daysBetween(a, b) {
  const d1 = dateFromKey(a);
  const d2 = dateFromKey(b);
  return Math.round((d2 - d1) / 86400000);
}

let data = ${initialData};
if (fm.fileExists(DATA_PATH)) {
  try { data = JSON.parse(fm.readString(DATA_PATH)); } catch (e) {}
}

// Ontvang live update vanuit Tien via "Werk streak-widget bij"
const qp = args.queryParameters || {};
if (qp.day && qp.streak !== undefined) {
  data = {
    streak: Math.max(0, parseInt(qp.streak, 10) || 0),
    best: Math.max(0, parseInt(qp.best, 10) || 0),
    count: Math.min(10, Math.max(0, parseInt(qp.count, 10) || 0)),
    day: String(qp.day),
    week: String(qp.week || "").split(",").map((x) => parseInt(x, 10) || 0).slice(-7)
  };
  while (data.week.length < 7) data.week.unshift(0);
  fm.writeString(DATA_PATH, JSON.stringify(data));
} else if (!fm.fileExists(DATA_PATH)) {
  fm.writeString(DATA_PATH, JSON.stringify(data));
}

const now = new Date();
const today = keyFromDate(now);
const diff = data.day ? daysBetween(data.day, today) : 0;

let streak = data.streak || 0;
let count = data.count || 0;
let week = Array.isArray(data.week) && data.week.length === 7 ? data.week.slice() : [0,0,0,0,0,0,0];

if (diff === 1) {
  count = 0;
  week = week.slice(1).concat([0]);
} else if (diff >= 2) {
  streak = 0;
  count = 0;
  week = [0,0,0,0,0,0,0];
}

const hour = now.getHours();
const doneToday = count >= 10;
const urgent = !doneToday && streak > 0 && hour >= 19;

let gradColors, titleColor, subColor, barTrack, barFill, emoji, statusText;
if (doneToday) {
  gradColors = [new Color("#ff8f3a"), new Color("#e65328")];
  titleColor = Color.white();
  subColor = new Color("#fff1e6");
  barTrack = new Color("#ffffff", 0.28);
  barFill = Color.white();
  emoji = "🔥";
  statusText = "✓ Vandaag is binnen!";
} else if (urgent) {
  gradColors = [new Color("#43122d"), new Color("#a81d2c")];
  titleColor = Color.white();
  subColor = new Color("#ffd6d9");
  barTrack = new Color("#ffffff", 0.22);
  barFill = new Color("#ff8f3a");
  emoji = "🔥";
  statusText = "⏰ Red je reeks vandaag!";
} else if (count > 0) {
  gradColors = [new Color("#fff5ec"), new Color("#ffd8bf")];
  titleColor = new Color("#292439");
  subColor = new Color("#7c5947");
  barTrack = new Color("#e86b3d", 0.18);
  barFill = new Color("#e86b3d");
  emoji = "🔥";
  statusText = "Nog " + (10 - count) + " dingen te gaan";
} else if (streak > 0) {
  gradColors = [new Color("#fff7f0"), new Color("#fde2ce")];
  titleColor = new Color("#292439");
  subColor = new Color("#7c5947");
  barTrack = new Color("#e86b3d", 0.18);
  barFill = new Color("#e86b3d");
  emoji = "🔥";
  statusText = "Houd je reeks levend";
} else {
  gradColors = [new Color("#f4f1f7"), new Color("#e4ddf0")];
  titleColor = new Color("#292439");
  subColor = new Color("#6e6880");
  barTrack = new Color("#292439", 0.12);
  barFill = new Color("#e86b3d");
  emoji = "🌱";
  statusText = "Start vandaag je reeks!";
}

function makeBar(width, height, pct) {
  const ctx = new DrawContext();
  ctx.size = new Size(width, height);
  ctx.opaque = false;
  ctx.respectScreenScale = true;
  const r = height / 2;
  const bg = new Path();
  bg.addRoundedRect(new Rect(0, 0, width, height), r, r);
  ctx.addPath(bg);
  ctx.setFillColor(barTrack);
  ctx.fillPath();
  if (pct > 0) {
    const fillW = Math.max(height, Math.round(width * pct));
    const fg = new Path();
    fg.addRoundedRect(new Rect(0, 0, fillW, height), r, r);
    ctx.addPath(fg);
    ctx.setFillColor(barFill);
    ctx.fillPath();
  }
  return ctx.getImage();
}

const w = new ListWidget();
const grad = new LinearGradient();
grad.colors = gradColors;
grad.locations = [0, 1];
w.backgroundGradient = grad;
w.url = URL_APP;
w.setPadding(14, 16, 14, 16);

const isMedium = config.widgetFamily === "medium";

if (isMedium) {
  const root = w.addStack();
  root.layoutHorizontally();
  root.centerAlignContent();

  const left = root.addStack();
  left.layoutVertically();
  left.size = new Size(125, 0);

  const brand = left.addText("✦ TIEN");
  brand.font = Font.boldRoundedSystemFont(11);
  brand.textColor = doneToday || urgent ? new Color("#ffffff", 0.85) : new Color("#e86b3d");

  left.addSpacer(4);

  const heroRow = left.addStack();
  heroRow.layoutHorizontally();
  heroRow.centerAlignContent();
  const em = heroRow.addText(emoji);
  em.font = Font.systemFont(34);
  heroRow.addSpacer(6);
  const num = heroRow.addText(String(streak));
  num.font = Font.boldRoundedSystemFont(40);
  num.textColor = titleColor;

  const lbl = left.addText(streak === 1 ? "dag op rij" : "dagen op rij");
  lbl.font = Font.semiboldRoundedSystemFont(13);
  lbl.textColor = subColor;

  left.addSpacer(6);

  const st = left.addText(statusText);
  st.font = Font.mediumSystemFont(11);
  st.textColor = subColor;
  st.lineLimit = 2;

  root.addSpacer(14);

  const right = root.addStack();
  right.layoutVertically();

  const progLabel = right.addText("Vandaag: " + count + " / 10");
  progLabel.font = Font.semiboldRoundedSystemFont(13);
  progLabel.textColor = titleColor;

  right.addSpacer(6);
  const barImg = right.addImage(makeBar(170, 9, count / 10));
  barImg.imageSize = new Size(170, 9);

  right.addSpacer(12);

  const daysRow = right.addStack();
  daysRow.layoutHorizontally();
  daysRow.spacing = 6;
  const dayNames = ["zo", "ma", "di", "wo", "do", "vr", "za"];
  for (let i = 0; i < 7; i++) {
    const d = new Date(now);
    d.setDate(now.getDate() - (6 - i));
    const col = daysRow.addStack();
    col.layoutVertically();
    col.centerAlignContent();

    const dn = col.addText(dayNames[d.getDay()]);
    dn.font = Font.mediumSystemFont(9);
    dn.textColor = subColor;

    col.addSpacer(3);

    const dot = col.addStack();
    dot.size = new Size(20, 20);
    dot.cornerRadius = 10;
    dot.centerAlignContent();
    const stateVal = week[i];
    if (stateVal === 2) {
      dot.backgroundColor = doneToday || urgent ? Color.white() : new Color("#e86b3d");
      const ck = dot.addText("✓");
      ck.font = Font.boldSystemFont(11);
      ck.textColor = doneToday || urgent ? new Color("#e65328") : Color.white();
    } else if (stateVal === 1) {
      dot.backgroundColor = doneToday || urgent ? new Color("#ffffff", 0.35) : new Color("#e86b3d", 0.25);
      const ck = dot.addText("·");
      ck.font = Font.boldSystemFont(12);
      ck.textColor = titleColor;
    } else {
      dot.backgroundColor = doneToday || urgent ? new Color("#ffffff", 0.16) : new Color("#292439", 0.08);
    }
  }
} else {
  const topRow = w.addStack();
  topRow.layoutHorizontally();
  const brand = topRow.addText("✦ TIEN");
  brand.font = Font.boldRoundedSystemFont(11);
  brand.textColor = doneToday || urgent ? new Color("#ffffff", 0.85) : new Color("#e86b3d");
  topRow.addSpacer();
  const badge = topRow.addText(count + "/10");
  badge.font = Font.semiboldRoundedSystemFont(11);
  badge.textColor = subColor;

  w.addSpacer(6);

  const hero = w.addStack();
  hero.layoutHorizontally();
  hero.centerAlignContent();
  const em = hero.addText(emoji);
  em.font = Font.systemFont(32);
  hero.addSpacer(6);
  const num = hero.addText(String(streak));
  num.font = Font.boldRoundedSystemFont(40);
  num.textColor = titleColor;

  const unit = w.addText(streak === 1 ? "dag op rij" : "dagen op rij");
  unit.font = Font.semiboldRoundedSystemFont(12);
  unit.textColor = subColor;

  w.addSpacer(8);
  const barImg = w.addImage(makeBar(128, 7, count / 10));
  barImg.imageSize = new Size(128, 7);

  w.addSpacer(6);
  const st = w.addText(statusText);
  st.font = Font.mediumSystemFont(11);
  st.textColor = subColor;
  st.lineLimit = 1;
}

Script.setWidget(w);
if (!config.runsInWidget) {
  await w.presentMedium();
}
Script.complete();`;
}

async function copyToClipboard(text, okMessage) {
  try {
    await navigator.clipboard.writeText(text);
    toast(okMessage);
  } catch {
    toast('Kopiëren lukte niet in deze browser.');
  }
}

$('copy-widget-script').addEventListener('click', () => {
  copyToClipboard(scriptableWidgetCode(), 'Duolingo-stijl streak-widget gekopieerd! Plak hem in Scriptable als "Tien".');
});
$('sync-widget-button').addEventListener('click', syncStreakWidget);
$('insight-sync-widget').addEventListener('click', syncStreakWidget);
$('celebrate-sync-widget').addEventListener('click', syncStreakWidget);
$('copy-coach-link').addEventListener('click', () => {
  copyToClipboard(`${location.origin}${location.pathname}?tab=coach`, 'Coach-link gekopieerd voor Apple Opdrachten.');
});

$('export-button').addEventListener('click', downloadText);
$('delete-button').addEventListener('click', async () => {
  if (!confirm('Weet je het zeker? Alle lijsten en je chatgeschiedenis worden verwijderd.')) return;
  try {
    await deleteAllData();
  } catch (error) {
    toast('Wissen mislukt: ' + error.message);
    return;
  }
  localStorage.removeItem(KEY.celebrated);
  localStorage.removeItem('tien.celebratedDay');
  Object.keys(localStorage)
    .filter((key) => key.startsWith(KEY.gateDone))
    .forEach((key) => localStorage.removeItem(key));
  delete $('weekly-text').dataset.generated;
  renderAll();
  toast('Alle lijsten en chatberichten zijn verwijderd.');
});

$('reflection-button').addEventListener('click', generateReflection);
$('weekly-button').addEventListener('click', generateWeekly);

$('read-next').addEventListener('click', async () => {
  const read = state.read;
  if (!read || !read.canAdvance) return;
  const items = read.entry.items.filter((item) => item.trim());
  if (read.index >= items.length - 1) {
    await closeRead(true);
  } else {
    read.index += 1;
    read.canAdvance = false;
    renderRead();
  }
});

$('read-close').addEventListener('click', () => closeRead(false));
$('celebrate-close').addEventListener('click', () => { $('celebration').hidden = true; });

document.addEventListener('visibilitychange', () => {
  if (!document.hidden) maybeGate();
});

if ('serviceWorker' in navigator && location.protocol === 'https:') {
  window.addEventListener('load', () => navigator.serviceWorker.register('sw.js?v=11').catch(() => {}));
}

initApp();
