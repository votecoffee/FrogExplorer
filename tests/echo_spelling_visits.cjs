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
    set id(value){elements.set(value,this)},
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
  "\nthis.api={model:createVisitModel(prompts,alternatives,patterns,partners),library:createCheckModel(checkLibrary),startingAction,startingGuide,teachingPlan,lessonLibrary,prompts,patterns,partners,clueWords,levels,review,practiceKeys,visits};",sandbox);
const {model:m,library,prompts,patterns,partners,clueWords,levels,review} = sandbox.api;
const day="2028-02-28";
const record=(rows,results,date=day,retry="")=>m.record(rows,new Map(Object.entries(results)),date,retry);
const words=rows=>rows.map(r=>r.word).join(" ");
const all=m.add([],prompts.keys());
assert.equal(all.length,3813);
assert.equal(m.encode(m.readProgress(m.encode(all),day).rows),m.encode(all));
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
  assert.equal(m.encode(m.readProgress(m.encode(series),date).rows),m.encode(series));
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
  assert.throws(()=>m.readProgress(JSON.stringify({...ok,rows:[{...ok.rows[0],...patch}]}),day));
}
for(const value of ["{","null",JSON.stringify({...ok,format:"other"}),JSON.stringify({...ok,rows:[]}),
                    JSON.stringify({...ok,rows:ok.rows.concat(ok.rows)}),JSON.stringify({...ok,name:"sample"})]){
  assert.throws(()=>m.readProgress(value,day));
}

// Separate whole-word accuracy and the selected feature. Help, passes and
// untried words never enter either independent denominator.
assert.equal(library.words.size,1332);
assert.equal(library.cards.length,222);
const checks=new Map();
for(const card of library.cards){
  const [u,v,w]=card.a.map(item=>item.word);
  checks.set(u,{mark:"whole",date:day});
  checks.set(v,{mark:"part",date:day});
  checks.set(w,{mark:"miss",date:day});
  const a=library.report(card.a,checks);
  assert.deepEqual([a.focus,a.whole,a.independent],[2,1,3]);
  assert.equal(a.practice.join(),[v,w].join());
  const [x,y,z]=card.b.map(item=>item.word);
  checks.set(x,{mark:"skip",date:day});
  checks.set(y,{mark:"help",date:day});
  const b=library.report(card.b,checks);
  assert.deepEqual([b.focus,b.whole,b.independent,b.skip,b.help],[0,0,0,1,1]);
  assert.equal(b.practice.join(),y);
  checks.set(z,{mark:"part",date:day});
  for(const {word} of card.a.concat(card.b))assert.equal(patterns.get(word).title,card.pattern);
}
const bytes=m.encode(all,checks);
assert(bytes.length<1024*1024);
const result=m.readProgress(bytes,day,library);
assert.equal(m.encode(result.rows,result.checks),bytes);
assert.equal(m.readProgress(m.encode([],checks),day,library).rows.length,0);
assert.equal(m.readProgress(m.encode(all),day,library).checks.size,0);
const shown=new Set(sandbox.api.practiceKeys.keys());
assert.equal(shown.size,1803);
const full=m.encode(all,checks,shown);
assert(Buffer.byteLength(full)<1024*1024);
const resume=m.readProgress(full,day,library);
assert.equal(m.encode(resume.rows,resume.checks,resume.shown),full);
assert.equal(result.shown.size,0);
const onlyPractice=JSON.parse(m.encode([],null,new Set(["pan","there've"])));
assert.equal(m.readProgress(JSON.stringify(onlyPractice),day,library).shown.size,2);
assert.throws(()=>m.mergeChecks(checks,m.readProgress(m.encode([],checks,shown),day,library)));
for(const invalid of [null,[],{},["pan","pan"],["mat"],["unlisted"],[123]]){
 assert.throws(()=>m.readProgress(JSON.stringify({...onlyPractice,shown:invalid}),day,library));
}
assert.throws(()=>m.readProgress(JSON.stringify({...onlyPractice,typed:"sample"}),day,library));
const one=JSON.parse(m.encode([],new Map([["mat",{mark:"part",date:day}]])));
const current=new Map([
  ["mat",{mark:"whole",date:day}],["fan",{mark:"help",date:"2028-02-27"}],
  ["jam",{mark:"skip",date:day}],["lap",{mark:"part",date:day}]
]);
const gameCopy={rows:[],checks:new Map([
  ["mat",{mark:"part",date:day}],["fan",{mark:"miss",date:day}],
  ["jam",{mark:"whole",date:"2028-02-27"}],["bag",{mark:"whole",date:day}]
])};
const untouched=m.encode(all,current);
const change=m.mergeChecks(current,gameCopy);
assert.deepEqual([change.added,change.updated,change.older,change.conflicts.join()],[1,1,1,"mat"]);
assert.equal(m.encode(all,current),untouched);
assert.equal(change.checks.get("fan").mark,"miss");
assert.equal(change.checks.get("mat").mark,"whole");
assert.equal(change.checks.get("jam").mark,"skip");
assert.equal(change.checks.get("lap").mark,"part");
assert.equal(change.checks.get("bag").mark,"whole");
assert.equal(m.encode(all,m.mergeChecks(change.checks,gameCopy).checks),m.encode(all,change.checks));
assert.throws(()=>m.mergeChecks(current,result));
assert.throws(()=>m.mergeChecks(current,{rows:[],checks:new Map()}));
assert.equal(m.mergeChecks(new Map(),{rows:[],checks}).checks.size,1332);
for(const invalid of [{},{nope:one.checks.mat},{mat:{mark:"alone",date:day}},
                       {mat:{mark:"part",date:"2028-03-01"}},{mat:{mark:"miss",date:"2027-02-29"}},
                       {mat:{mark:"part",date:day,name:"learner"}},{mat:null},[]]){
  assert.throws(()=>m.readProgress(JSON.stringify({...one,checks:invalid}),day,library));
}

// Selecting a lesson never changes a check or the queue. A later independent
// visit can change the recommendation without rewriting the original mark.
const plan=(results=checks,rows=[])=>sandbox.api.teachingPlan(library,sandbox.api.lessonLibrary,results,rows);
assert.equal(plan().plan.length,222);
for(const item of plan().all){
  assert.equal(item.reason,"miss");
  assert.equal(item.lesson.pattern,item.pattern.title);
  assert.equal(item.lesson.key,library.cards[item.index].key);
  assert.equal(item.forms.a.focus,2);
  for(const marked of item.lesson.examples){
    const w=marked.replace(/[\[\]]/g,"");
    assert.equal(patterns.get(w),item.pattern);
    assert(!library.words.has(w));
  }
}
const dated=pairs=>new Map(Object.entries(pairs).map(([word,mark])=>[word,{mark,date:day}]));
assert.equal(plan(dated({mat:"skip"}),initial).plan.length,0);
const mixed=dated({mat:"part",sheep:"miss",shop:"miss",bit:"help",net:"skip",bug:"whole",hot:"miss"});
const queue=record(m.add([],["sunset","hot"]),{sunset:"miss",hot:"alone"},"2028-02-29");
const original=m.encode(queue,mixed);
const ordered=plan(mixed,queue).plan;
assert.equal(ordered.map(r=>r.reason).join(),"miss,part,help,inspect,apply,apply");
assert.equal(ordered[0].evidence.miss.join(),"sheep,shop");
assert.equal(ordered[1].lesson.lesson,"F002");
assert.equal(ordered[3].evidence.inspect.join(),"sunset");
assert.equal(ordered[4].evidence.later.join(),"hot");
assert.equal(ordered[4].forms.a.miss,1);
assert.equal(m.encode(queue,mixed),original);
const restored=m.readProgress(original,"2028-02-29",library);
assert.equal(JSON.stringify(plan(restored.checks,restored.rows).plan),JSON.stringify(ordered));
const sameDay=record(initial,{mat:"alone"});
assert.equal(plan(dated({mat:"miss"}),sameDay).plan[0].reason,"miss");
assert.equal(plan(dated({mat:"part"}),sameDay).plan[0].reason,"part");
const older=record(initial,{mat:"miss"},"2028-02-27");
assert.equal(plan(dated({mat:"whole"}),older).plan[0].reason,"apply");
assert.equal(plan(new Map(),older).plan[0].reason,"inspect");
assert.equal(plan(dated({mat:"miss",sheep:"miss",shop:"miss"})).plan[0].lesson.key,"P009");

// The recommendation uses only the selected form, independent of word order.
const {startingAction,startingGuide}=sandbox.api;
const outcomes={};
const choices=["","skip","help","miss","part","whole"];
for(const a of choices)for(const b of choices)for(const c of choices){
  const slots=library.cards[1].a;
  const marks=new Map();
  [a,b,c].forEach((mark,i)=>{if(mark)marks.set(slots[i].word,{mark,date:day})});
  const code=startingAction(library.report(slots,marks));
  assert(startingGuide.actions[code]);
  outcomes[code]=(outcomes[code]||0)+1;
}
assert.deepEqual(outcomes,{open:1,skip:7,help:37,whole:19,part:61,mixed:66,again:15,repeat:10});
const click=id=>el(id).onclick();
click("openVisits");
// With a comparison export, verify every slot against both live and printed prompts.
const comparePackets=new Map();
if(process.argv[3]){
  const page=fs.readFileSync(process.argv[3],"utf8");
  const book=JSON.parse(page.split('<script id="library" type="application/json">')[1].split("</script>")[0]);
  assert.equal(book.role,0);
  for(const card of book.cards)for(const item of card.items){
    comparePackets.set(item.target,{pattern:card.pattern,...item});
  }
  assert.equal(comparePackets.size,1803);
}
// Continue follows every set in order. Manual choices remain available for repeats.
click("openPractice");
// Include headings and instructions in the audit. A label like "Date"
// can give away a short spelling even when both sentences are clean.
for(const level of levels){
  el("moreLevel").value=level.id;
  el("moreLevel").onchange();
  for(const lesson of sandbox.api.lessonLibrary.filter(item=>item.level===level.id)){
    el("morePattern").value=lesson.key;
    el("morePattern").onchange();
    const buttons=el("moreSets").children;
    for(const [index,button] of buttons.entries()){
      assert(!el("moreContinue").hidden);
      assert(el("moreContinue").textContent.startsWith("Continue · Set "+(index+1)+" ·"));
      click("moreContinue");
      const printed=el("morePaper").children.flatMap(n=>[n.textContent,...n.children.map(child=>child.textContent)]);
      const tokens=new Set(clueWords(printed.join(" ")));
      for(let i=2;i<el("morePaper").children.length;i++){
        const prompt=["moreBack","moreStep","moreTip","moreFirst","moreSecond","moreHint","moreNext"]
          .map(id=>el(id).textContent).join(" ");
        const live=["moreHint","moreFirst","moreSecond"].map(id=>el(id).textContent);
        click("moreStudy");
        const word=el("moreAnswer").textContent;
        if(process.argv[3]){
          const item=comparePackets.get(word);
          assert.ok(item,word);
          assert.deepEqual([lesson.key,index+1,i-1],[item.pattern,item.batch,item.position]);
          assert.deepEqual(live,[item.hint,...item.lines]);
          const row=el("morePaper").children[i].children;
          assert.deepEqual(row.map(n=>n.textContent),[(i-1)+" · "+item.hint,...item.lines]);
          comparePackets.delete(word);
        }
        assert(!tokens.has(word)&&!clueWords(prompt).includes(word),lesson.key+" discloses "+word);
        click("moreRetry");
        assert(!clueWords(el("moreStep").textContent).includes(word));
        click("moreNext");
      }
    }
    assert(el("moreContinue").hidden);
    assert(!el("moreSets").children[0].disabled);
  }
}
assert.equal(comparePackets.size,0);
click("moreBack");click("moreReturn");
assert(!el("saveVisits").disabled);
sandbox.confirm=()=>false;
assert.equal(sandbox.api.visits.reset(),false);
click("openPractice");
assert.equal(el("morePattern").value,"P222");
assert(el("moreContinue").hidden);
click("moreBack");click("moreReturn");
sandbox.confirm=()=>true;
assert(sandbox.api.visits.reset());
click("openPractice");
assert.equal(el("morePattern").value,"P001");
el("moreLevel").value=levels[0].id;
el("moreLevel").onchange();
el("morePattern").value="P002";
el("morePattern").onchange();
assert.equal(el("moreSets").children.length,5);
el("moreSets").children[0].onclick();
assert.equal(el("moreFirst").textContent,"Use a frying ____.");
assert.equal(el("moreSecond").textContent,"Oil sizzles in the flat ____.");
assert.equal(el("moreAnswer").textContent,"");
click("moreStudy");
assert.equal(el("moreAnswer").textContent,"pan");
const paper=el("morePaper").children;
assert.equal(paper.length,5);
assert.equal(paper[2].children[2].textContent,"Oil sizzles in the flat ____.");
assert(!/\b(pan|dam|ant)\b/i.test(JSON.stringify(paper)));
click("moreRetry");
assert.equal(el("moreAnswer").textContent,"");
el("moreInput").value="  Pan ";
el("moreForm").onsubmit({preventDefault(){}});
assert.equal(el("moreTip").textContent,"After study");
assert.equal(el("moreStep").textContent,"Spelling matches");
click("moreNext");
assert.equal(el("moreInput").value,"");
click("moreNext");
click("moreChoose");
assert.equal(el("moreContinue").textContent,"Continue · Set 1 · 2 words");
click("moreContinue");
assert.equal(el("morePaper").children.length,4);
click("moreStudy");
assert.equal(el("moreAnswer").textContent,"dam");
click("moreBack");
assert.equal(el("morePaper").children.length,0);
assert(el("visits").hidden&&!el("moreCover").hidden);
click("moreReturn");
assert(el("morePanel").hidden&&!el("visits").hidden);
assert(!el("saveVisits").disabled);
assert(sandbox.api.visits.reset());
assert(el("saveVisits").disabled);
click("openStarts");
const select=(id,value)=>{el(id).value=value;el(id).onchange()};
assert.equal(el("startPick").children.length,23);
select("startPick","0");
assert(el("startSwitch").hidden&&el("startSave").disabled);
assert.equal(el("startRows").children.length,4);
for(let i=6;i<el("startPick").children.length-1;i++){
  select("startPick",String(i));
  assert.equal(el("startRows").children.length,8);
}
select("startPick","1");
const openShortA=()=>el("startRows").children[0].children[1].onclick();
openShortA();
assert.equal(el("checkForm").value,"a");
assert(el("checkForm").disabled&&el("checkLevel").disabled);
const markStart=(i,mark)=>{
  const field=el("checkWords").children[i].children[1];
  field.value=mark;
  field.onchange();
  assert(el("closeChecks").disabled);
  click("recordCheck");
};
markStart(0,"miss");
assert.match(el("checkNext").textContent,/Check one more word/);
click("closeChecks");
assert(!el("startPanel").hidden&&el("visits").hidden);
assert.match(el("startSummary").textContent,/1 of 2/);
select("startForm","b");
assert.match(el("startSummary").textContent,/0 of 2/);
openShortA();
assert.equal(el("checkForm").value,"b");
assert.match(el("checkNext").textContent,/Try one word/);
click("closeChecks");
select("startForm","a");
openShortA();
markStart(0,"remove");
click("closeChecks");
assert(el("startSave").disabled);
click("startBack");
click("openChecks");
assert(!el("checkForm").disabled&&!el("checkLevel").disabled);
click("closeChecks");
// A partial visit and undo must preserve unmarked items and the caller's list.
el("visitStarter").value="0";
click("visitAdd");
const items=()=>el("visitWords").children;
assert.equal(items().length,levels[0].starter.words.length);
const choice=items()[0].children[1];
choice.value="miss";
choice.onchange();
assert(el("saveVisits").disabled);
assert(el("addGameChecks").disabled);
assert(el("openChecks").disabled);
assert(el("openStarts").disabled);
assert(el("openPractice").disabled);
assert(el("openLessons").disabled);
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
assert.equal(el("addGameChecks").disabled,false);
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
