// Generate fictional visits from the actual offline fieldbook. No player data.
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");
const path = require("node:path");
if (!process.argv[2]) throw Error("Supply an unused output path for the comparison cases");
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
const instrumented = code.replace(/}\s*$/, "window.compare={edgeBank,vowelBank,altBank,longBank,reportFor,reportChoices,repairOptions,vowelDetail,letterFamilies,relativeOptions,earlyMarks,edgeTask,visitOutcome,pairFields,edgeParts};}");
vm.runInNewContext(instrumented.replace("/*COURSE_DATA*/null", () => JSON.stringify(payload)), fieldbook);
const {edgeBank,vowelBank,altBank,longBank,reportFor,reportChoices,repairOptions,vowelDetail,letterFamilies,relativeOptions,earlyMarks,edgeTask,visitOutcome,pairFields,edgeParts} = fieldbook.window.compare;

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
const bank = syllables ? longBank : alternatives ? altBank : vowels ? vowelBank : edgeBank;
for (const [id,card] of Object.entries(bank.cards)) {
  for (const [dir,edge] of Object.entries(card.modes)) {
    for (const [f,pair] of Object.entries(card.forms)) {
      const visit = {id,dir,edge,f,pair,fresh:edge !== "context"};
      const parts = pairFields(visit);
      const boards = pair.map((_,turn) => edgeTask({...visit,turn}).print);
      const labels = examples[parts.length].map(rows => visitOutcome({...visit,rows}).label);
      const report = syllables ? reportFor({...visit,rows:[{mark:"ok"},{mark:"skip"}]}) : null;
      routes.push({id,dir,edge,f,parts,boards,labels,detail:vowelDetail(visit) || [],report:report || {}});
      comparisons += labels.length;
    }
  }
}
assert.equal(routes.length,syllables ? 88 : alternatives ? 116 : vowels ? 166 : 302);
fs.writeFileSync(process.argv[2],JSON.stringify({examples,routes,reportChoices,repairOptions,families:Object.fromEntries(letterFamilies),relativeOptions}),{flag:"wx",encoding:"utf8"});
console.log("FIELDBOOK_CASES",routes.length,"routes",comparisons,"judgments");
