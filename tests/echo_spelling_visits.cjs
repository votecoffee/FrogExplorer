// Exercise the generated single-file caller with Node's built-ins, without a browser.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const html = fs.readFileSync(process.argv[2],"utf8");
const code = html.split("<script>")[1].split("</script>")[0];
const elements = new Map();
function element(){
  return {
    children:[],value:"",
    replaceChildren(...items){this.children=items},
    append(...items){this.children.push(...items)},
    setAttribute(){},focus(){}
  };
}
for(const [,id] of html.matchAll(/ id="([^"]+)"/g))elements.set(id,element());
const el = id=>elements.get(id);
let now="2028-02-28T12:00:00";
const sandbox = {
  Date:class extends Date {constructor(value=now){super(value)}},
  document:{getElementById:el,createElement:element,querySelectorAll:()=>[]},
  Option:class {},window:{addEventListener(){}}
};
// Only skip the unrelated initial draw and sentence-mode routing.
new vm.Script(code);
vm.runInNewContext(code.slice(0,code.lastIndexOf("\npopulate();"))+
  "\nthis.api={model:createVisitModel(prompts,alternatives,patterns,partners),prompts,patterns,partners,clueWords,levels,review};",sandbox);
const {model:m,prompts,patterns,partners,clueWords,levels,review} = sandbox.api;
const day="2028-02-28";
const record=(rows,results,date=day,retry="")=>m.record(rows,new Map(Object.entries(results)),date,retry);
const words=rows=>rows.map(r=>r.word).join(" ");
const all=m.add([],prompts.keys());
assert.equal(all.length,3330);
assert.equal(m.encode(m.restore(m.encode(all),day)),m.encode(all));
assert(m.encode(all).length<1024*1024);
assert.equal(m.focus(all).length,0);
const groups=new Set();
for(const {word} of all){
  const [group]=m.focus(record(m.add([],[word]),{[word]:"miss"}));
  assert.equal(group.pattern,patterns.get(word));
  groups.add(group.pattern);
  assert(group.examples.length>=4,word);
  const excluded=new Set([word,partners.get(word)?.[0],...clueWords(prompts.get(word))]);
  for(const {word:w,clue} of group.examples){
    assert.equal(patterns.get(w),group.pattern);
    assert(!excluded.has(w));
    assert(!clueWords(clue).includes(word));
    excluded.add(w);
    excluded.add(partners.get(w)?.[0]);
  }
}
assert.equal(groups.size,222);
assert.equal(m.focus(record(all,{[all[0].word]:"help"}))[0].examples.length,0);
assert.equal(clueWords("A pilot‘s map of the pilots’ route.").join(" "),"a pilot's map of the pilots' route");

const initial=m.add([],["mat","bit","fan","we","research","pilot's","pilots'","sky","sunset","device","devise","mat","unknown"]);
assert.equal(initial.length,11);
const marked=record(initial,{mat:"miss",bit:"skip",fan:"help",we:"alone"});
assert.equal(initial[0].mark,"new");
assert.equal(words(m.agenda(marked,day).ready),"research pilot's pilots' sky sunset device devise mat bit fan");
assert.equal(words(m.agenda(marked,"2028-02-29").ready).split(" ")[0],"we");
assert.equal(m.focus(record(initial,{mat:"skip"})).length,0);
const [priority]=m.focus(marked);
assert.equal(priority.miss[0],"mat");
assert.equal(priority.help[0],"fan");
assert(priority.examples.every(e=>!initial.some(r=>r.word===e.word)));
assert.throws(()=>record(marked,{we:"alone"}));
assert.throws(()=>record(marked,{fan:"alone"}));
assert.throws(()=>record(marked,{bit:"alone"},day,"bit"));
assert.throws(()=>record(marked,{fan:"alone",mat:"alone"},day,"fan"));
assert.throws(()=>record(marked,{research:"wrong"}));
const targeted=record(marked,{fan:"alone"},day,"fan");
assert.equal(words(m.agenda(targeted,day).waiting),"we fan");
assert.equal(m.focus(targeted)[0].help.length,0);
assert.equal(m.encode(m.add(targeted,["fan","we"])),m.encode(targeted));
const different=record(m.add([],["mat","bit","discreet","sunset","discrete","devise"]),{
  mat:"help",bit:"miss",discreet:"miss",sunset:"skip",discrete:"miss",devise:"help"
});
assert.equal(m.focus(different).length,3);
assert.equal(m.focus(different)[0].miss.length,2);

let series=m.add([],["mat"]);
for(const [i,date] of [day,"2028-02-29","2028-03-03","2028-03-10","2028-03-24","2028-04-23"].entries()){
  if(i)assert.equal(m.nextDate(series[0]),date);
  series=record(series,{mat:"alone"},date);
  assert.equal(series[0].step,i+1);
  assert.equal(m.agenda(series,date).ready.length,0);
  assert.equal(m.encode(m.restore(m.encode(series),date)),m.encode(series));
}
assert.equal(m.agenda(series,"2029-05-23").done.length,1);
assert.throws(()=>record(series,{mat:"alone"},"2029-05-23"));
const late=record(record(initial,{mat:"alone"}),{mat:"alone"},"2028-12-30");
assert.equal(m.nextDate(late.at(-1)),"2029-01-02");
for(const mark of ["miss","help","skip"]){
  const retry=record(late,{mat:mark},"2029-01-02");
  assert.equal(retry.at(-1).step,0);
  assert.equal(m.focus(retry).length,mark==="skip"?0:1);
}
const ok=JSON.parse(m.encode(record(m.add([],["mat"]),{mat:"alone"})));
for(const patch of [{word:"?"},{mark:"new"},{mark:"toString"},{step:0},{step:7},{step:1.5},
                    {date:"2028-03-05"},{date:"2027-02-29"},{date:""},{debug:true}]){
  assert.throws(()=>m.restore(JSON.stringify({...ok,rows:[{...ok.rows[0],...patch}]}),day));
}
for(const value of ["{","null",JSON.stringify({...ok,format:"other"}),JSON.stringify({...ok,rows:[]}),
                    JSON.stringify({...ok,rows:ok.rows.concat(ok.rows)}),JSON.stringify({...ok,name:"sample"})]){
  assert.throws(()=>m.restore(value,day));
}

// A partial visit and undo must preserve unmarked items and the caller's list.
const click=id=>el(id).onclick();
click("openVisits");
el("visitStarter").value="0";
click("visitAdd");
const items=()=>el("visitWords").children;
assert.equal(items().length,levels[0].starter.words.length);
const choice=items()[0].children[1];
choice.value="miss";
choice.onchange();
assert(el("saveVisits").disabled);
click("recordVisit");
assert.equal(el("visitPractice").hidden,false);
const card=el("visitPractice").children.at(-1);
const pager=card.children.find(e=>e.className==="actions");
const examples=card.children[card.children.indexOf(pager)-1];
const seen=new Set();
for(;;){
  assert(examples.children.length>0&&examples.children.length<=4);
  for(const line of examples.children){
    const word=line.children[0].textContent;
    assert(!seen.has(word));
    seen.add(word);
  }
  if(pager.children[0].textContent==="First examples")break;
  pager.children[0].onclick();
}
assert(seen.size>4);
assert(pager.children[1].textContent.endsWith(" of "+seen.size));
pager.children[0].onclick();
assert(pager.children[1].textContent.startsWith("1–4"));
assert.equal(el("saveVisits").disabled,false);
const undo=()=>el("visitResult").children.at(-1).children.at(-1).children.at(-1).onclick();
now="2028-02-29T12:00:00";
click("leaveVisits");
click("openVisits");
assert.match(el("visitTitle").textContent,/Feb 29/);
undo();
assert.match(el("visitTitle").textContent,/Feb 28/);
assert.equal(items()[0].children[1].value,"miss");
assert.equal(items()[1].children[1].value,"");
click("clearVisit");
assert.match(el("visitTitle").textContent,/Feb 29/);
assert(el("recordVisit").disabled);
assert.equal(review.size,0);
