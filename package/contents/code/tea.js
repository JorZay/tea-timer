.pragma library

// Session logic, free of QML so that tests/tea.test.js can run it.
//
// A session is never modified in place: every function returns a new one.
//   name      tea name (its title)
//   subtitle  tea subtitle, "" if it has none
//   temperature  suggested water temperature in °C, 0 if it has none
//   dose      grams of tea per 100 ml of water, 0 if it has none
//   template  the tea's configured durations, for "reset"
//   steeps    durations for this session, in seconds
//   current   index of the infusion being made, or to be made next
//   state     "ready" | "running" | "paused" | "done"
//   deadline  running: end time, in ms since the epoch
//   remaining paused: ms left

const MAX_SECONDS = 24 * 3600;
const MAX_CELSIUS = 100;
const MAX_DOSE = 100;
const MAX_VESSEL = 5000;

// "45", "45s", "1:30", "2m", "1m30s", "1m 30" -> seconds; null if not valid
function parseDuration(text) {
    const s = String(text).trim().toLowerCase();
    let m;
    let seconds;
    if ((m = /^(\d+):([0-5]?\d)$/.exec(s))) {
        seconds = Number(m[1]) * 60 + Number(m[2]);
    } else if ((m = /^(\d+)\s*m(?:in)?(?:\s*(\d+)\s*s?)?$/.exec(s))) {
        seconds = Number(m[1]) * 60 + Number(m[2] || 0);
    } else if ((m = /^(\d+)\s*s?$/.exec(s))) {
        seconds = Number(m[1]);
    } else {
        return null;
    }
    return seconds >= 1 && seconds <= MAX_SECONDS ? seconds : null;
}

// "5, 5, 10, 1:30" -> { steeps, error }, where error is the first bad entry
function parseSteeps(text) {
    const parts = String(text).split(/[,;]/).map(p => p.trim());
    if (parts.length > 1 && parts[parts.length - 1] === "") {
        parts.pop(); // trailing comma
    }
    const steeps = [];
    for (const part of parts) {
        const seconds = parseDuration(part);
        if (seconds === null) {
            return { steeps: null, error: part };
        }
        steeps.push(seconds);
    }
    return { steeps: steeps, error: null };
}

// 5 -> "5s", 60 -> "1m", 90 -> "1m30s"
function formatDuration(seconds) {
    const m = Math.floor(seconds / 60);
    const s = seconds % 60;
    if (m === 0) {
        return s + "s";
    }
    return m + "m" + (s ? String(s).padStart(2, "0") + "s" : "");
}

function formatSteeps(steeps) {
    return steeps.map(formatDuration).join(", ");
}

// Countdown: rounds up, so it reaches 0:00 only when the time is over
function formatClock(ms) {
    const total = Math.max(0, Math.ceil(ms / 1000));
    return Math.floor(total / 60) + ":" + String(total % 60).padStart(2, "0");
}

function total(steeps) {
    return steeps.reduce((a, b) => a + b, 0);
}

function validSteeps(steeps) {
    return Array.isArray(steeps) && steeps.length > 0
        && steeps.every(s => Number.isInteger(s) && s >= 1 && s <= MAX_SECONDS);
}

function parseTeas(json) {
    try {
        const teas = JSON.parse(json);
        return Array.isArray(teas)
            ? teas.filter(t => t && typeof t.name === "string" && validSteeps(t.steeps))
                .map(t => ({ id: idOf(t), name: t.name, subtitle: subtitleOf(t), temperature: temperatureOf(t), dose: doseOf(t), steeps: t.steeps }))
            : [];
    } catch (e) {
        return [];
    }
}

// Teas and sessions saved before subtitles and temperatures existed have none
function subtitleOf(t) {
    return typeof t.subtitle === "string" ? t.subtitle : "";
}

// Identifies a tea for its last use, also after a rename; teas saved before
// ids existed are identified by their title and subtitle
function idOf(t) {
    return typeof t.id === "string" && t.id !== "" ? t.id : t.name + "\n" + subtitleOf(t);
}

function newTeaId(now, random) {
    return "t" + now.toString(36) + Math.floor(random * 1e8).toString(36);
}

function temperatureOf(t) {
    return validTemperature(t.temperature) ? t.temperature : 0;
}

function validTemperature(c) {
    return Number.isInteger(c) && c >= 1 && c <= MAX_CELSIUS;
}

// "85", " 85 " -> 85; "" -> 0 (none); anything else -> null
function parseTemperature(text) {
    const s = String(text).trim();
    if (s === "") {
        return 0;
    }
    const c = /^\d+$/.test(s) ? Number(s) : NaN;
    return validTemperature(c) ? c : null;
}

function doseOf(t) {
    return validDose(t.dose) ? t.dose : 0;
}

function validDose(g) {
    return Number.isFinite(g) && g > 0 && g <= MAX_DOSE;
}

// Grams per 100 ml: "5", "5.5", "5,5" -> a number, to 0.1 g; "" -> 0 (none);
// anything else -> null
function parseDose(text) {
    const s = String(text).trim().replace(",", ".");
    if (s === "") {
        return 0;
    }
    const g = /^\d+(\.\d*)?$|^\.\d+$/.test(s) ? Math.round(Number(s) * 10) / 10 : NaN;
    return validDose(g) ? g : null;
}

// 5 -> "5", 5.25 -> "5.3"
function formatGrams(g) {
    return String(Math.round(g * 10) / 10);
}

// The vessel's volume in ml, 100 if it is not valid
function vesselOf(ml) {
    return Number.isInteger(ml) && ml >= 1 && ml <= MAX_VESSEL ? ml : 100;
}

// Grams of tea for a vessel, at a dose in grams per 100 ml
function gramsFor(dose, ml) {
    return dose * ml / 100;
}

function parseSession(json) {
    try {
        const s = JSON.parse(json);
        const ok = s && typeof s.name === "string"
            && validSteeps(s.template) && validSteeps(s.steeps)
            && Number.isInteger(s.current) && s.current >= 0 && s.current < s.steeps.length
            && ["ready", "running", "paused", "done"].includes(s.state)
            && (s.state !== "running" || Number.isFinite(s.deadline))
            && (s.state !== "paused" || Number.isFinite(s.remaining));
        return ok ? Object.assign({}, s, { subtitle: subtitleOf(s), temperature: temperatureOf(s), dose: doseOf(s) }) : null;
    } catch (e) {
        return null;
    }
}

function newSession(tea) {
    return {
        name: tea.name,
        subtitle: subtitleOf(tea),
        temperature: temperatureOf(tea),
        dose: doseOf(tea),
        template: tea.steeps.slice(),
        steeps: tea.steeps.slice(),
        current: 0,
        state: "ready",
        deadline: 0,
        remaining: 0
    };
}

function start(s, now) {
    if (s.state !== "ready" && s.state !== "paused") {
        return s;
    }
    const ms = s.state === "paused" ? s.remaining : s.steeps[s.current] * 1000;
    return Object.assign({}, s, { state: "running", deadline: now + ms, remaining: 0 });
}

function pause(s, now) {
    return s.state === "running"
        ? Object.assign({}, s, { state: "paused", remaining: Math.max(0, s.deadline - now) })
        : s;
}

// Back to the start of the current infusion
function cancel(s) {
    return isSteeping(s) ? Object.assign({}, s, { state: "ready" }) : s;
}

function finish(s) {
    return s.current + 1 < s.steeps.length
        ? Object.assign({}, s, { state: "ready", current: s.current + 1 })
        : Object.assign({}, s, { state: "done" });
}

function select(s, index) {
    return isSteeping(s) ? s : Object.assign({}, s, { state: "ready", current: index });
}

function isSteeping(s) {
    return s.state === "running" || s.state === "paused";
}

function remainingMs(s, now) {
    switch (s.state) {
    case "running": return Math.max(0, s.deadline - now);
    case "paused": return s.remaining;
    case "ready": return s.steeps[s.current] * 1000;
    default: return 0;
    }
}

// First infusion that has not begun; steeps.length if there is none left
function firstPending(s) {
    return s.state === "ready" ? s.current : s.current + 1;
}

// Refused if one of them would leave the valid range: clamping only that one
// would flatten the progression, and the opposite change would not undo it.
function canAdjust(s, delta) {
    const pending = s.steeps.slice(firstPending(s));
    return pending.length > 0 && pending.every(t => t + delta >= 1 && t + delta <= MAX_SECONDS);
}

// Add delta seconds to every infusion that has not begun
function adjust(s, delta) {
    if (!canAdjust(s, delta)) {
        return s;
    }
    const from = firstPending(s);
    return Object.assign({}, s, { steeps: s.steeps.map((t, i) => i >= from ? t + delta : t) });
}

// One more infusion at the end, continuing the last increase
function addInfusion(s) {
    const n = s.steeps.length;
    const last = s.steeps[n - 1];
    const step = n > 1 ? Math.max(0, last - s.steeps[n - 2]) : 0;
    const next = Object.assign({}, s, { steeps: s.steeps.concat(Math.min(MAX_SECONDS, last + step)) });
    return s.state === "done" ? Object.assign(next, { state: "ready", current: n }) : next;
}

function canReset(s) {
    const from = firstPending(s);
    return s.steeps.some((t, i) => i >= from && i < s.template.length && t !== s.template[i]);
}

// Pending infusions back to the template; added ones stay as they are
function reset(s) {
    const from = firstPending(s);
    return Object.assign({}, s, {
        steeps: s.steeps.map((t, i) => i >= from && i < s.template.length ? s.template[i] : t)
    });
}

// Last use of each tea: { id: ms since the epoch }
function parseLastUsed(json) {
    try {
        const used = JSON.parse(json);
        const result = {};
        if (used && typeof used === "object" && !Array.isArray(used)) {
            for (const id of Object.keys(used)) {
                if (Number.isFinite(used[id])) {
                    result[id] = used[id];
                }
            }
        }
        return result;
    } catch (e) {
        return {};
    }
}

// Records a use, and forgets teas that no longer exist
function markUsed(lastUsed, id, now, teas) {
    const result = {};
    for (const tea of teas) {
        if (tea.id in lastUsed) {
            result[tea.id] = lastUsed[tea.id];
        }
    }
    result[id] = now;
    return result;
}

// Most recently used first; teas never used follow, in the configured order
function byLastUsed(teas, lastUsed) {
    return teas.map((tea, index) => ({ tea: tea, index: index, used: lastUsed[tea.id] ?? -Infinity }))
        .sort((a, b) => b.used - a.used || a.index - b.index)
        .map(entry => entry.tea);
}

// What every instance of the widget shares, kept in each one's settings as a
// copy: "changed" is when it last changed, in ms since the epoch
function sharedKeys() {
    return ["teas", "lastUsed", "session", "vessel", "soundEnabled", "soundFile", "soundVolume",
        "soundRepeats", "showNotification", "changed"];
}

// The newer of two copies of the shared state; on a tie, the one in use
function newer(current, copy) {
    return !current || (copy.changed || 0) > (current.changed || 0) ? copy : current;
}

// The values of keys that differ between two copies, or null if none do
function differences(current, copy, keys) {
    const result = {};
    let any = false;
    for (const key of keys) {
        if (key in copy && copy[key] !== current[key]) {
            result[key] = copy[key];
            any = true;
        }
    }
    return any ? result : null;
}

// Lower case and without accents, so that "te" finds "Té"
function fold(text) {
    const s = String(text).toLowerCase();
    return typeof s.normalize === "function" ? s.normalize("NFD").replace(/[\u0300-\u036f]/g, "") : s;
}

// Every word of the query appears in the title or the subtitle
function matches(tea, query) {
    const words = fold(query).split(/\s+/).filter(w => w !== "");
    const text = fold(tea.name + " " + tea.subtitle);
    return words.every(w => text.includes(w));
}

// Quoted for sh: the file paths of import and export go through a shell
function shellQuote(text) {
    return "'" + String(text).replace(/'/g, "'\\''") + "'";
}

function exportTeas(teas) {
    return JSON.stringify({
        format: "tea-infusions",
        version: 1,
        teas: teas.map(t => {
            const tea = { id: t.id, name: t.name };
            if (t.subtitle) {
                tea.subtitle = t.subtitle;
            }
            if (t.temperature) {
                tea.temperature = t.temperature;
            }
            if (t.dose) {
                tea.dose = t.dose;
            }
            tea.steeps = t.steeps;
            return tea;
        })
    }, null, 2)
        // each list of times on one line
        .replace(/\[\s+([\d,\s]+?)\s+\]/g, (m, list) => "[" + list.split(/,\s*/).join(", ") + "]") + "\n";
}

// An id not in taken (a Set), based on id
function uniqueId(id, taken) {
    let result = id;
    for (let n = 2; taken.has(result); n++) {
        result = id + "-" + n;
    }
    return result;
}

// Reads an export of this widget, a bare list of teas, or a tea app export
// whose teas have "infusions": [{"duration": seconds}, ...].
// -> { teas, skipped, error }: error is "json", "format" or "empty", else null
function importTeas(text) {
    let data;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return { teas: [], skipped: 0, error: "json" };
    }
    const list = Array.isArray(data) ? data : data && Array.isArray(data.teas) ? data.teas : null;
    if (!list) {
        return { teas: [], skipped: 0, error: "format" };
    }
    const teas = [];
    const taken = new Set();
    let skipped = 0;
    for (const t of list) {
        const name = t && typeof t.name === "string" ? t.name.trim() : "";
        const steeps = !t ? null
            : Array.isArray(t.steeps) ? t.steeps
            : Array.isArray(t.infusions) ? t.infusions.map(i => i && typeof i === "object" ? i.duration : i)
            : null;
        if (name === "" || !validSteeps(steeps)) {
            skipped++;
            continue;
        }
        const subtitle = subtitleOf(t).trim();
        const id = typeof t.id === "string" && t.id !== "" ? t.id
            : typeof t.id === "number" ? String(t.id)
            : name + "\n" + subtitle;
        const tea = { id: uniqueId(id, taken), name: name, subtitle: subtitle, temperature: temperatureOf(t), dose: doseOf(t), steeps: steeps.slice() };
        taken.add(tea.id);
        teas.push(tea);
    }
    return { teas: teas, skipped: skipped, error: teas.length > 0 ? null : "empty" };
}
