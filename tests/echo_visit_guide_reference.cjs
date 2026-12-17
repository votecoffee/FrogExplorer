// Compare the game's helper suggestions with the actual offline fieldbook.
// These are fictional decisions. Nothing is read from a player profile.
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");
const assert = require("node:assert/strict");
if (!process.argv[2]) throw Error("Supply an unused output path for the first visit cases");
const read = name => fs.readFileSync(path.join(__dirname,"../docs/echo-valley",name),"utf8");
const payload = ["course.json","checks.json"].map(name => JSON.parse(read(name)));
const script = read("helper.html").split("<script>")[1].split("</script>")[0];
const controls = {};
const fieldbook = {window:{scrollTo(){}},document:{getElementById:id=>controls[id]??={},querySelectorAll:()=>[]},console};
const instrumented = script.replace(/}\s*$/, "window.ref={visitStarts,visitOutcome,visitAdvice,playAdvice,earlyPair,edgeCards,pairFields,earlyMarks,letterTask,actions};}");
vm.runInNewContext(instrumented.replace("/*COURSE_DATA*/null",()=>JSON.stringify(payload)),fieldbook);
const {visitStarts,visitOutcome,visitAdvice,playAdvice,earlyPair,edgeCards,pairFields,earlyMarks,letterTask,actions} = fieldbook.window.ref;
function advice(v) {
  const result = visitOutcome(v);
  const html = visitAdvice(v,result);
  const match = html.match(/^<aside><b>(.*?)<\/b><br>(.*?)<\/aside>$/);
  assert.ok(match || !html);
  return {result:result.label,advice:match ? match.slice(1) : []};
}
const pairs=[], letters=[], play=[];
for (const id of visitStarts.flatMap(setting=>setting[3])) {
  if (id.startsWith("O")) {
    for (const field of ["first","later","none"]) {
      const rows=[{},{}];
      if (field !== "none") rows[field==="first" ? 0 : 1][field]="gesture";
      const text=playAdvice({key:id,rows}).replace("<aside><b>Optional play · no score</b><br>","").replace("</aside>","");
      play.push({id,rows,text});
    }
    continue;
  }
  if (id === "LM") {
    for (const f of ["A","B"]) for (const casing of ["lower","upper"]) for (const act of Object.keys(actions)) {
      if (act === "segment") continue;
      const task=letterTask(id,f,act,casing);
      for (const mark of [null,...Object.keys(earlyMarks)]) {
        const rows=[mark ? {mark} : {}];
        letters.push({id,f,casing,act,rows,...advice({id,task,rows})});
      }
    }
    continue;
  }
  if (!edgeCards[id] && id !== "F001") continue;
  for (const f of ["A","B"]) for (const dir of ["read","spell"]) {
    const card=edgeCards[id];
    const pair=card ? card.forms[f] : earlyPair(id,f,dir);
    const edge=card?.modes[dir];
    const visit={id,f,dir,pair,edge,fresh:true};
    const fields=card ? pairFields(visit) : [];
    const examples=[];
    const add=(rows,options={})=>examples.push({rows,...options,...advice({...visit,rows,...options})});
    const row=mark=>({mark,parts:fields.map(()=>"Observed"),familiarity:"Known word"});
    add([{},{}]);
    for (const left of Object.keys(earlyMarks)) {
      add([row(left),{}]);
      for (const right of Object.keys(earlyMarks)) add([row(left),row(right)]);
    }
    for (const mark of ["ok","target"]) {
      add([row(mark),row(mark)],{fresh:false});
      add([row(mark),{...row(mark),replay:true}]);
      if (id==="F001") add([row(mark),{}],{fresh:false,missing:["m"]});
      if (payload[1].focus.derivation.cards[id]) {
        add([row(mark),{...row(mark),familiarity:"Unfamiliar word"}]);
        add([{...row(mark),familiarity:"Unsure"},row(mark)]);
      }
      for (let i=0;i<fields.length;i++) {
        for (const value of ["Changed","With support","Unclear","Open"]) {
          const responses=[row(mark),row(mark)];
          for (const item of responses) item.parts[i]=value;
          add(responses);
        }
      }
    }
    pairs.push({id,f,dir,words:pair.map(x=>x.word),fields,examples});
  }
}
assert.equal(pairs.length,32);
assert.equal(letters.length,216);
assert.equal(play.length,9);
fs.writeFileSync(process.argv[2],JSON.stringify({settings:visitStarts,pairs,letters,play}),{flag:"wx",encoding:"utf8"});
console.log("FIRST_VISIT_REFERENCE",pairs.length,"directional routes",pairs.reduce((n,p)=>n+p.examples.length,0),"pair cases",letters.length,"letter cases",play.length,"play cases");
