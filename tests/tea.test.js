// Run with: node --test
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const source = fs.readFileSync(path.join(__dirname, "../package/contents/code/tea.js"), "utf8")
    .replace(".pragma library", "");
const names = [...source.matchAll(/^function (\w+)/gm)].map(m => m[1]);
const Tea = new Function(source + `; return { ${names.join(", ")} };`)();

const tea = { name: "T", subtitle: "S", temperature: 85, steeps: [5, 5, 10, 15, 20] };
const infuse = s => Tea.finish(Tea.start(s, 0));

test("durations", () => {
    for (const [text, want] of [["5", 5], [" 45s ", 45], ["1:30", 90], ["2m", 120], ["1m30s", 90],
        ["1m 30", 90], ["2 min", 120], ["0", null], ["", null], ["x", null], ["1:75", null], ["-5", null], ["1.5", null]])
        assert.strictEqual(Tea.parseDuration(text), want, text);
    for (const s of [1, 59, 60, 61, 90, 3600, 3661])
        assert.strictEqual(Tea.parseDuration(Tea.formatDuration(s)), s);
    assert.deepStrictEqual(Tea.parseSteeps("5, 5,10 , 1:30,").steeps, [5, 5, 10, 90]);
    assert.strictEqual(Tea.parseSteeps("5, abc, 10").error, "abc");
    assert.strictEqual(Tea.parseSteeps("").steeps, null);
    assert.strictEqual(Tea.formatClock(4001), "0:05");
    assert.strictEqual(Tea.formatClock(90000), "1:30");
});

test("after the 2nd infusion, +2 changes only the following ones", () => {
    const s = Tea.adjust(infuse(infuse(Tea.newSession(tea))), 2);
    assert.deepStrictEqual(s.steeps, [5, 5, 12, 17, 22]);
    assert.deepStrictEqual(tea.steeps, [5, 5, 10, 15, 20]);
    assert.deepStrictEqual(Tea.reset(s).steeps, tea.steeps);
});

test("adjusting while one is running leaves that one alone", () => {
    const s = Tea.adjust(Tea.start(infuse(Tea.newSession(tea)), 1000), 2);
    assert.deepStrictEqual(s.steeps, [5, 5, 12, 17, 22]);
    assert.strictEqual(s.deadline, 6000);
});

test("a decrease below 1s is refused as a whole", () => {
    const s = Tea.newSession(tea);
    assert.ok(!Tea.canAdjust(s, -5));
    assert.strictEqual(Tea.adjust(s, -5), s);
    assert.deepStrictEqual(Tea.adjust(s, -4).steeps, [1, 1, 6, 11, 16]);
});

test("pause, resume, cancel", () => {
    let s = Tea.pause(Tea.start(Tea.newSession(tea), 0), 2000);
    assert.strictEqual(Tea.remainingMs(s, 99999), 3000);
    s = Tea.start(s, 100000);
    assert.strictEqual(s.deadline, 103000);
    s = Tea.cancel(s);
    assert.strictEqual(Tea.remainingMs(s, 0), 5000);
    assert.strictEqual(s.current, 0);
});

test("end of the session and one more", () => {
    let s = Tea.newSession(tea);
    for (let i = 0; i < 5; i++) s = infuse(s);
    assert.strictEqual(s.state, "done");
    assert.ok(!Tea.canAdjust(s, 1));
    s = Tea.addInfusion(s);
    assert.deepStrictEqual([s.state, s.current, s.steeps[5]], ["ready", 5, 25]);
});

test("temperatures", () => {
    for (const [text, want] of [["85", 85], [" 100 ", 100], ["", 0], ["  ", 0], ["0", null], ["101", null],
        ["85.5", null], ["-5", null], ["85C", null], ["x", null]])
        assert.strictEqual(Tea.parseTemperature(text), want, JSON.stringify(text));
});

test("stored data", () => {
    const s = Tea.start(Tea.newSession(tea), 5);
    assert.strictEqual(s.subtitle, "S");
    assert.deepStrictEqual(Tea.parseSession(JSON.stringify(s)), s);
    assert.strictEqual(s.temperature, 85);
    const { subtitle, temperature, ...old } = s; // saved before subtitles and temperatures
    assert.deepStrictEqual(Tea.parseSession(JSON.stringify(old)), { ...s, subtitle: "", temperature: 0 });
    for (const bad of ["", "null", "{}", "[]", JSON.stringify({ ...s, current: 9 })])
        assert.strictEqual(Tea.parseSession(bad), null);
    assert.deepStrictEqual(Tea.parseTeas('[{"name":"a","steeps":[]},{"name":"b","steeps":[3]},null]'), [{ id: "b\n", name: "b", subtitle: "", temperature: 0, steeps: [3] }]);
    assert.strictEqual(Tea.parseTeas('[{"name":"b","subtitle":"2023 spring","steeps":[3]}]')[0].subtitle, "2023 spring");
    assert.strictEqual(Tea.parseTeas('[{"name":"b","temperature":85,"steeps":[3]}]')[0].temperature, 85);
    assert.strictEqual(Tea.parseTeas('[{"name":"b","temperature":101,"steeps":[3]}]')[0].temperature, 0);
    const xml = fs.readFileSync(path.join(__dirname, "../package/contents/config/main.xml"), "utf8");
    const defaults = Tea.parseTeas(/<default>(\[.*\])<\/default>/.exec(xml)[1]);
    assert.deepStrictEqual(defaults.map(t => t.name), ["Green", "White", "Oolong", "Black", "Pu-erh"]);
    assert.strictEqual(new Set(defaults.map(t => t.id)).size, 5);
});

test("last used first, the others in the configured order", () => {
    const teas = ["a", "b", "c", "d"].map(id => ({ id: id, name: id, subtitle: "" }));
    let used = Tea.parseLastUsed("");
    assert.deepStrictEqual(Tea.byLastUsed(teas, used).map(t => t.id), ["a", "b", "c", "d"]);
    used = Tea.markUsed(used, "c", 100, teas);
    used = Tea.markUsed(used, "b", 200, teas);
    assert.deepStrictEqual(Tea.byLastUsed(teas, used).map(t => t.id), ["b", "c", "a", "d"]);
    used = Tea.markUsed(used, "c", 300, teas);
    assert.deepStrictEqual(Tea.byLastUsed(teas, used).map(t => t.id), ["c", "b", "a", "d"]);
    assert.deepStrictEqual(Tea.markUsed({ gone: 1, b: 2 }, "a", 3, teas), { b: 2, a: 3 });
    assert.deepStrictEqual(Tea.parseLastUsed(JSON.stringify(used)), used);
    for (const bad of ["x", "[]", "null", '{"a":"1"}']) assert.deepStrictEqual(Tea.parseLastUsed(bad), {});
    assert.notStrictEqual(Tea.newTeaId(1, 0.5), Tea.newTeaId(1, 0.6));
});

test("search in title and subtitle", () => {
    const green = { name: "Green Tea", subtitle: "Gong Fu Style Brewing" };
    for (const q of ["", "  ", "green", "GREEN", "gong fu", "fu green", "brew"]) assert.ok(Tea.matches(green, q), q);
    for (const q of ["oolong", "green western", "sencha"]) assert.ok(!Tea.matches(green, q), q);
    assert.ok(Tea.matches({ name: "Té verd", subtitle: "" }, "te verd"));
});
