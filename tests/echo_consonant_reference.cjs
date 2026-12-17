// Generate fictional visits from the actual offline fieldbook. No player data.
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");
const path = require("node:path");
if (!process.argv[2]) throw Error("Supply an unused output path for the comparison cases");
const derivation = process.argv[3] === "derivation";
const endings = process.argv[3] === "endings";
const syllables = process.argv[3] === "syllables";
const alternatives = process.argv[3] === "alternatives";
const vowels = process.argv[3] === "vowels";
const root = path.join(__dirname, "../docs/echo-valley");
const read = file => fs.readFileSync(path.join(root, file), "utf8");
const code = read("helper.html").split("<script>")[1].split("</script>")[0];
const payload = ["course.json","checks.json"].map(name => JSON.parse(read(name)));
const controls = {};
const document = {
  getElementById: id => controls[id] ??= {},
  querySelectorAll: () => []
};
const fieldbook = {document,window:{scrollTo(){}},console};
// Expose the private functions only inside this test's copy of run(c,b).
const instrumented = code.replace(/}\s*$/, "window.compare={edgeBank,vowelBank,altBank,longBank,endingBank,endingOptions,derivationBank,wordDetails,reportFor,reportChoices,repairOptions,vowelDetail,letterFamilies,relativeOptions,earlyMarks,edgeTask,visitOutcome,pairFields,edgeParts};}");
vm.runInNewContext(instrumented.replace("/*COURSE_DATA*/null", () => JSON.stringify(payload)), fieldbook);
const {edgeBank,vowelBank,altBank,longBank,endingBank,endingOptions,derivationBank,wordDetails,reportFor,reportChoices,repairOptions,vowelDetail,letterFamilies,relativeOptions,earlyMarks,edgeTask,visitOutcome,pairFields,edgeParts} = fieldbook.window.compare;

function cases(n) {
  const rows = [];
  const all = Array(n).fill("Observed");
  for (const left of Object.keys(earlyMarks)) {
    for (const right of Object.keys(earlyMarks)) {
      rows.push([{mark:left,parts:all},{mark:right,parts:all}]);
    }
  }
  rows.push([{},{}],[{mark:"target"},{}],[{mark:"target"},{mark:"target"}],
    [{mark:"ok",parts:all},{mark:"ok",parts:all,replay:true}]);
  const patterns = [all];
  for (let i=0;i<n;i++) {
    for (const option of edgeParts.filter(value => value !== "Observed")) {
      const parts = [...all];
      parts[i] = option;
      patterns.push(parts);
    }
  }
  if (n > 1) patterns.push(Array(n).fill("Changed"));
  for (const left of patterns) for (const right of patterns) {
    for (const mark of ["ok","target"]) rows.push([{mark,parts:left},{mark,parts:right}]);
  }
  return rows;
}

const examples = [0,1,2,3].map(cases);
const routes = [];
let comparisons = 0;
// Include missing turns, individual skips and repeats at each position.
function mixedExamples() {
  const rows = [];
  const marks = Object.keys(earlyMarks);
  for (const first of marks) for (const second of marks) for (const third of marks) {
    rows.push([first,second,third].map(mark => ({mark,parts:Array(3).fill("Observed")})));
  }
  for (let turn=0;turn<3;turn++) {
    rows.push([0,1,2].map(i => i < turn ? {mark:"ok"} : {}));
    rows.push([0,1,2].map(i => ({mark:"ok",replay:i===turn})));
  }
  return rows;
}
const mixed = endings ? mixedExamples() : [];
if (derivation) {
  // A judgment requires a known spoken word. Exercise the parts grid
  // first with familiar words, then vary each follow-up independently.
  for (const group of examples) for (const rows of group) {
    for (const row of rows) if (row.mark) row.familiarity = "Known word";
  }
}
const bank = derivation ? derivationBank : endings ? endingBank : syllables ? longBank : alternatives ? altBank : vowels ? vowelBank : edgeBank;
for (const [id,card] of Object.entries(bank.cards)) {
  for (const [dir,edge] of Object.entries(card.modes)) {
    for (const [f,pair] of Object.entries(card.forms)) {
      const visit = {id,dir,edge,f,pair,fresh:edge !== "context"};
      const parts = pairFields(visit);
      const boards = pair.map((_,turn) => edgeTask({...visit,turn}).print);
      const rowsToCheck = pair.length === 3 ? mixed : examples[parts.length];
      const labels = rowsToCheck.map(rows => visitOutcome({...visit,rows}).label);
      if (derivation) {
        const tasks = pair.map((_,turn) => edgeTask({...visit,turn}));
        const options = Object.fromEntries(Object.entries(wordDetails).filter(([k]) => dir === "read" || k !== "rhythm"));
        const extra = [];
        for (const [field,choices] of Object.entries(options)) for (const value of [null,...choices.slice(1)]) {
          for (const turn of [0,1]) for (const mark of ["ok","target"]) {
            const responses = pair.map(() => ({
              mark, familiarity:"Known word",
              parts:parts.map((_,i) => mark === "target" && i === 0 ? "Changed" : "Observed")
            }));
            if (value === null) delete responses[turn][field];
            else responses[turn][field] = value;
            extra.push({responses,label:visitOutcome({...visit,rows:responses}).label});
          }
        }
        routes.push({id,dir,edge,f,parts,tasks,options,extra,labels});
        comparisons += labels.length + extra.length;
        continue;
      }
      if (endings) {
        const tasks = pair.map((_,turn) => edgeTask({...visit,turn}));
        const options = endingOptions(visit);
        const extra = [];
        for (const ending of options.slice(1)) for (const mark of ["target","ok"]) {
          const responses = pair.map(() => {
            const values = Array(parts.length).fill("Observed");
            if (mark === "target") values[dir === "read" ? 1 : 2] = "Changed";
            return {mark,parts:values};
          });
          responses.at(-1).ending = ending;
          extra.push({responses,label:visitOutcome({...visit,rows:responses}).label});
        }
        routes.push({id,dir,edge,f,parts,tasks,options:{ending:options},extra,labels});
        comparisons += labels.length + extra.length;
        continue;
      }
      const report = syllables ? reportFor({...visit,rows:[{mark:"ok"},{mark:"skip"}]}) : null;
      routes.push({id,dir,edge,f,parts,boards,labels,detail:vowelDetail(visit) || [],report:report || {}});
      comparisons += labels.length;
    }
  }
}
assert.equal(routes.length,derivation ? 128 : endings ? 108 : syllables ? 88 : alternatives ? 116 : vowels ? 166 : 302);
fs.writeFileSync(process.argv[2],JSON.stringify({examples,mixed,routes,reportChoices,repairOptions,families:Object.fromEntries(letterFamilies),relativeOptions}),{flag:"wx",encoding:"utf8"});
console.log("FIELDBOOK_CASES",routes.length,"routes",comparisons,"judgments");
