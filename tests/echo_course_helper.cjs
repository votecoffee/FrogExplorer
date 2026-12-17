// Run the exact offline helper script against a DOM stub, with no browser dependencies.
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");
if (!process.argv[2]) throw Error("Supply the HTML file built by scripts/echo_course.py --html");
const file = fs.readFileSync(process.argv[2],"utf8");
const code = file.split("<script>")[1].split("</script>")[0];
const container=()=>({
  get innerHTML(){return this.content||""},
  set innerHTML(html){
    for(const [,action] of html.matchAll(/on(?:click|change|input)="([^"]*)"/g))new vm.Script(action);
    this.content=html;
  }
});
const app=container(), list=container(), form={value:"A"}, mode={value:"both"};
let ids=[];
const controls={app,list,found:container(),form,mode,notice:{textContent:""}};
const document={getElementById:id=>controls[id],querySelectorAll:s=>s===".printOnly"?[]:ids.map(value=>({value}))};
const window = {scrollTo:()=>{}};
vm.runInNewContext(code,{document,window,console});
const w=window;
const see=s=>assert.ok(app.innerHTML.includes(s),s+" not found in "+app.innerHTML.slice(-450));
const start=(items,letters="A",dir="both")=>{ids=items;form.value=letters;mode.value=dir;w.start()};
see("Shared play");
w.library();assert.ok(list.innerHTML.includes('F125'));
w.filterList("F089");assert.ok(list.innerHTML.includes("Two closed"));
start(["F050","F089"]);
see("paid");w.markTurn('H');see("paint");w.markTurn("H");see("Time for a break");w.next();see("napkin");w.markTurn("I");see("main");
w.showWord();see("main");assert.ok(!app.innerHTML.includes("Ai inside"));w.pauseCheck();w.next();w.markTurn("I");w.markTurn("H");w.markTurn("H");
see("F050 · Ai inside words · spell");see("F089 · Two closed parts · read");
start(["F050"]);w.markTurn("I");w.markTurn("I");see("Rehearsal");see("Practice");
start(["F051"],"A","spell");w.markTurn("H");w.markTurn("I");see("Check again");
start(["F061"],"B","read");w.markTurn("H");w.markTurn("O");see("H/O");
start(["O01"]);see("fox");w.markTurn("P");see("Play");
start(["LM"]);see("map");w.markTurn("H");see("mitt");w.markTurn("H");see("Time for a break");w.next();w.markTurn("S");see("LM · M / m · spell");
w.pin("F122");see("family choice");w.removeGoal("F122");
w.defer("F089");assert.ok(!app.innerHTML.includes("F089 · Two closed parts · read</p>"));
start(["F078"],"A","spell");w.markTurn("I");assert.ok(!app.innerHTML.includes("Take a break"));
start(["F113"],"B","read");w.markTurn("H");w.stop();see("Check again");
let [c,b]=JSON.parse(code.split("const payload=")[1].split(";\nif(payload")[0]);
for(let id of Object.keys(b.starts))w.setup(id);
for(let course of [...c.oral,...c.letters,...c.lessons]){w.lesson(course.id);see(course.id);w.setup(course.id);see("Begin")}
for(let v of c.chapters){w.passage(v.id);see(v.text)}
console.log("OK: all 163 lesson + setup views, 12 readings, 6 routes, independent directions, mixed and partial results, family selection, repeat protection and learner view");

const fresh=()=>{
  const window={scrollTo:()=>{}};
  vm.runInNewContext(code,{document,window,console});
  return window;
};
const activate=(win,key,direction="read",letter="A",later=false)=>{
  const id=key.split(".")[0];
  ids=[id]; form.value=letter; mode.value=direction==="meaning"?"read":direction;
  if(key.includes("."))controls["focus-"+id]={value:key};
  controls["later-"+id]={checked:later};
  controls.notice.textContent=""; win.setup(id,key); win.start();
};
const absent=s=>assert.ok(!app.innerHTML.includes(s),"Unexpected "+s);
// Every helper route must round-trip through paper without copying a record,
// a learner response or an answer. Inspect the closures only in this test.
const returnsBook=()=>{
 const p={scrollTo:()=>{}};
 const anchor="Object.assign(window,{returnMenu,";
 vm.runInNewContext(code.replace(anchor,"window.views=()=>({sheetKeys,sheetTasks,returnFields,returnGuide,returnPlans,returnGate,returnReview,returnToday,returnChoices,exposed,notes,earlyVisits,playVisits,secondary,edgeCards});"+anchor),{document,window:p,console});
 return p;
};
const setupReturn=(p,n=0)=>{
 const v=p.views(),r=v.returnPlans[n],c=v.returnChoices(r);
 for(const [k,value] of Object.entries({first:"2024-03-01",taught:"2024-03-02",before:"Repeated prompt",
     practice:"Prompt or model supplied",material:c.material[0],history:c.history[0]}))p.returnSet(n,k,value);
 return r;
};
{
 const p=returnsBook(),v=p.views(),routes=new Set();
 let tasks=0;
 controls.returnCode={value:"",focus(){}};
 controls.returnNotice={textContent:""};
 for(const key of v.sheetKeys){
  for(const [i,task] of v.sheetTasks(key).entries()){
   tasks++;
   for(const f of ["A","B"]){
    p.returnChoose(key,f,i);
    for(const [j,part] of v.returnFields(key,task).entries()){
     const route=[key,f,task,part].join(" / ");
     assert.ok(!routes.has(route));routes.add(route);
     controls.returnCode.value="  "+route.toUpperCase().replaceAll(" / ","/")+" ";
     p.returnFromPaper();see(route);absent("undefined");
     const r=v.returnPlans.at(-1),n=v.returnPlans.length-1;
     assert.equal(r.code,route);assert.equal(r.source,undefined);
     assert.equal(v.returnPlans.length,routes.size);
     assert.ok(v.returnGuide(r).every(x=>x.length>20));
     const c=v.returnChoices(r);
     assert.ok(c.response.length>1);assert.equal(!!c.second,key!=="LM"&&!v.secondary[key]);
     setupReturn(p,n);
     assert.equal(v.returnGate(r).ready,f==="A"&&key!=="F001",route);
     p.returnPrint(n);see(route);see("2024-03-01");see("Observation choices");absent("undefined");
     if(v.secondary[key])absent(v.secondary[key].forms.B.passage);
     if(v.edgeCards[key])for(const x of v.edgeCards[key].forms.B)if(x.line)absent(x.line);
    }
   }
  }
 }
 assert.deepEqual([v.sheetKeys.length,tasks,routes.size],[38,57,596]);
 controls.returnCode.value="F043.long / A / Read / Final e";
 p.returnFromPaper();assert.match(controls.returnNotice.textContent,/Check the full/);
 for(const args of [["F043.long","C",1,1],["LM","A",12,0],["LM","A",0,-1],["constructor","A",0,0]])p.returnAdd(...args);
 assert.deepEqual([v.returnPlans.length,v.exposed.size,v.notes.size,v.earlyVisits.length,v.playVisits.length],[596,0,0,0,0]);
 delete controls.returnNotice;delete controls.returnCode;
 const another=returnsBook().views();assert.equal(another.returnPlans.length,0);
 console.log("OK: 596 private teaching routes, 38 cards and 57 tasks, both source forms and print copies");
}
{
 const p=returnsBook(),v=p.views();
 p.visitMenu("A");see("Teach and revisit");
 const open=app.innerHTML.match(/onclick="([^"]+)">Teach and revisit</)[1];
 vm.runInNewContext(open,p);see("Find this route");
 p.edgeBegin("F043.long","A","spell",true);
 for(const i of [0,1]){
  p.earlyTurn(0,i);
  ["Observed","Changed","Observed"].forEach((m,j)=>p.edgePart(0,j,m));
  p.earlyMark(0,"target");
 }
 p.plan();see("returnChoose('F043.long','A',1,0)");
 p.returnChoose("F043.long","A",1,0);see("Try focused practice · Final e");
 p.returnAdd("F043.long","A",0,0,0);assert.equal(v.returnPlans.length,0);
 p.returnAdd("F043.long","A",1,1,0);see("Target difficulty (Changed)");
 const r=setupReturn(p);
 assert.equal(r.first,v.returnToday());assert.equal(v.returnGate(r).ready,false);
 p.edgePart(0,1,"Observed");p.earlyMark(0,"other");
 p.returnPrint(0);see("Other feature (Observed)");absent("Try focused practice");
 p.plan();see("Return plans");
}
{
 const p=returnsBook(),v=p.views();
 p.returnAdd("F043.long","A",1,1);
 const r=setupReturn(p);
 p.returnEdit(0);see("Open Form B with helper");
 for(const [k,val] of [["first","2024-02-30"],["taught","2099-05-10"],["second","<note>"],["key","F001"],["after","unknown"]]){
  const old=r[k];p.returnSet(0,k,val);
  if(k==="first"||k==="taught"){
   assert.equal(r[k],"");assert.equal(v.returnGate(r).ready,false);p.returnSet(0,k,old);
  }else assert.equal(r[k],old);
 }
 for(const [k,val] of [["first","2024-03-03"],["taught",v.returnToday()],["first",""],["material","Same item"],
    ["material","Related form or shared base"],["material","Known item in new context"],["history","Already used"],["history","Unsure"]]){
  const old=r[k];p.returnSet(0,k,val);
  assert.equal(v.returnGate(r).ready,false);
  p.returnPreview(0);absent("Open Form B with helper");
  p.returnSet(0,k,old);
 }
 p.returnPreview(0);see("PRIVATE · FORM B · Spell");assert.equal(v.exposed.size,0);
 p.edgeBegin("F043.long","B","read",true);p.earlyBoard(0);absent("Return plans");
 p.returnEdit(0);see("already been encountered");absent("Open Form B with helper");
 p.returnSet(0,"later","2024-03-02");assert.match(v.returnReview(r),/same-day/);
 p.returnSet(0,"later","2024-03-04");assert.match(v.returnReview(r),/open/);
 p.returnSet(0,"response","Observed");p.returnSet(0,"after","No added cue");
 assert.match(v.returnReview(r),/Only one turn/);
 p.returnSet(0,"second","Unclear");assert.match(v.returnReview(r),/Review assistance/);
 p.returnSet(0,"second","Changed");assert.match(v.returnReview(r),/turns differ/);
 p.returnSet(0,"response","Changed");assert.match(v.returnReview(r),/Check the other parts/);
 p.returnSet(0,"history","Already used");p.returnPrint(0);
 see("Repeated prompt → No added cue");see("Keep independent transfer open");absent("Open Form B");
 assert.equal(v.earlyVisits.length,1);
}
{
 const p=returnsBook(),v=p.views();
 p.returnAdd("F001","A",1,0);const r=setupReturn(p);
 p.returnEdit(0);see("Check letter history");
 p.editHistory("read","seven","B");assert.equal(v.returnGate(r).ready,false);
 p.editHistory("spell","seven","B");assert.equal(v.returnGate(r).ready,true);
 p.returnPreview(0);see("FORM B");assert.equal(v.earlyVisits.length,0);
 p.beginLetter("LM","A","name","upper");p.earlyMark(0,"help");p.plan();see("returnChoose('LM','A',10,0)");
 p.returnAdd("LM","A",10,0);const s=setupReturn(p,1);
 p.returnPreview(1);
 assert.deepEqual([v.earlyVisits[1].act,v.earlyVisits[1].casing,v.earlyVisits[1].f],["name","upper","B"]);
 assert.equal(v.returnGate(s).ready,false);
}
{
 const p=returnsBook(),v=p.views();
 p.beginPlay("O05.choose","A");p.playNote(0,0,"first","private description");p.plan();see("returnChoose('O05.choose','A',0,0)");
 p.returnAdd("O05.choose","A",0,0,0);absent("private description");
 p.returnAdd("O05.choose","A",0,0);const r=setupReturn(p,1);
 p.returnPreview(1);assert.equal(v.playVisits.length,2);assert.equal(v.returnGate(r).ready,false);
 p.returnSet(1,"later","2024-03-05");p.returnSet(1,"after","No added cue");p.returnSet(1,"response","Modeled together");
 assert.match(v.returnReview(r),/Review assistance/);
 p.pilotNote("F120.port","A",3,"Needed support");p.plan();see("returnChoose('F120.port','A',0,0)");
 p.returnAdd("F120.port","A",0,3,0);see("Earlier observation · Needed support");
 p.returnAdd("F120.port","A",0,3);const s=setupReturn(p,3);
 p.returnPreview(3);see("F120.port / FORM B");
 p.pilotView("F120.port","B","words");p.returnEdit(3);see("already has a record or an encounter");
 p.returnSet(3,"second","Independent");assert.equal(s.second,undefined);
 p.returnSet(3,"later","2024-03-04");p.returnSet(3,"after","No added cue");p.returnSet(3,"response","Skipped");
 assert.match(v.returnReview(s),/Leave the affected task open/);
 console.log("OK: later dates, support, corrections, letter history, play, reserved forms and cross-direction encounters");
}
// Helpers can rehearse the same fictional response without entering a player
// record, a form exposure or the review denominator. Inspect the case data only
// inside this test so the UI must still wait for the final choice.
{
 const p={scrollTo(){}};
 const source=code.replace("Object.assign(window,{rehearsalMenu,",
  "window.inspectTraining=()=>({rehearsals,visitStarts,exposed:[...exposed]});Object.assign(window,{rehearsalMenu,");
 vm.runInNewContext(source,{document,window:p,console});
 p.beginPlay("O05.choose","A");p.playNote(0,0,"first","private play words");
 p.sheetStart("A","F043.long",1);p.sheetFinish(0,0);p.sheetEntry(0,1);p.sheetFinish(0,1);
 p.includeSheets(0,true);const tally=app.innerHTML;
 p.plan();const plan=app.innerHTML;
 const {rehearsals:cases,visitStarts,exposed}=p.inspectTraining();
 assert.equal(cases.length,24);
 assert.equal(new Set(cases.map(c=>c.id)).size,cases.length);
 assert.deepEqual(new Set(cases.map(c=>c.key)),new Set(visitStarts.flatMap(group=>group[3])));
 for(const key of new Set(cases.map(c=>c.key))){
  const tasks=cases.filter(c=>c.key===key).map(c=>c.task);
  if(tasks.includes("Read"))assert.ok(tasks.includes("Spell"));
 }
 p.visitMenu("B");see("Practice observing");see("rehearsalMenu(1,'B')");
 p.sheetMenu("B");see("rehearsalMenu(1,'B')");
 controls.practiceNotice={textContent:""};
 let decisions=0;
 for(const count of [1,2]){
  p.rehearsalMenu(count,"B");
  see("Practice observing");see("visitMenu('B')");absent("private play words");
  for(const c of cases)see("rehearse('"+c.id+"',"+count+",'B')");
  for(const c of cases){
   p.rehearse(c.id,count,"B");see(c.key+" · "+c.task);
   assert.ok(app.innerHTML.replace(/<[^>]*>/g,"").includes(c.scene));
   if(c.id==="R12"){see('<b class="spelled">C A P</b>');see('<b class="spelled">P E L E</b>')}
   absent("private play words");absent(c.reason);absent(c.next);absent("Worked label");
   assert.equal((app.innerHTML.match(/<select /g)||[]).length,c.fields.length);
   const untouched=app.innerHTML;
   p.rehearsalFinish(c.id,0);assert.equal(app.innerHTML,untouched);
   assert.ok(controls.practiceNotice.textContent.includes(c.fields[0][1]));
   p.rehearsalHandoff(c.id);p.rehearse("other",count,"B");p.rehearse(c.id,0,"B");
   p.rehearsalPick(c.id,0,0,"invalid");p.rehearsalPick(c.id,0,-1,"Open");p.rehearsalPick(c.id,1,0,"Open");
   p.rehearsalPick("other",0,0,"Open");p.rehearsalFinish(c.id,0);assert.equal(app.innerHTML,untouched);
   const answer=side=>c.fields.forEach(([,name,label],j)=>{
    see(name);see('value="'+label+'"');p.rehearsalPick(c.id,side,j,label);
   });
   if(count===1)answer(0);
   else c.fields.forEach((f,j)=>p.rehearsalPick(c.id,0,j,"Open"));
   p.rehearsalFinish(c.id,0);
   if(count===2){
    see("Pass the screen");absent(c.scene);absent("Worked label");absent("<select");absent("My plan");
    p.rehearsalFinish(c.id,1);p.rehearsalHandoff("unknown");see("Pass the screen");
    p.rehearsalHandoff(c.id);see("Helper 2 of 2");absent("Helper 1");absent("selected");absent(c.reason);
    p.rehearsalFinish(c.id,1);absent("Compare the observations");
    answer(1);p.rehearsalPick(c.id,0,0,c.fields[0][2]);p.rehearsalFinish(c.id,1);
    assert.equal((app.innerHTML.match(/Helper 1 · Open/g)||[]).length,c.fields.length);
    assert.equal((app.innerHTML.match(/Helpers differ/g)||[]).length,c.fields.filter(f=>f[2]!=="Open").length);
   }else{
    decisions+=c.fields.length;
    assert.equal((app.innerHTML.match(/Matches the example/g)||[]).length,c.fields.length);
   }
   see(c.reason);see(c.next);absent("private play words");absent("<select");
   for(const [,,label] of c.fields)see("Worked label · "+label);
   p.rehearsalMenu(count,"B");p.rehearsalFinish(c.id,0);absent(c.reason);
  }
 }
 assert.equal(decisions,72);
 p.rehearse("R12",1,"A");cases[11].fields.forEach((_,i)=>p.rehearsalPick("R12",0,i,"Open"));
 p.rehearsalFinish("R12",0);see("Discuss this choice");see("Written vowel");see("Final e");
 p.rehearse("R12",1,"A");p.rehearsalFinish("R12",0);absent("Worked label");
 p.rehearsalMenu();p.sheetAgreement();assert.equal(app.innerHTML,tally);
 p.plan();assert.equal(app.innerHTML,plan);assert.deepEqual(p.inspectTraining().exposed,exposed);
 const clean=fresh();clean.rehearsalHandoff("R12");clean.rehearsalFinish("R12",0);absent("Worked label");
 delete controls.practiceNotice;
}
console.log("OK: 24 fictional cases across 14 starting activities, 72 labels, solo and paired rehearsal, private handoff and unchanged visits");
// Compare two transcribed paper records without accessing the underlying session.
{
 const p=fresh(),before=()=>app.innerHTML;
 p.beginPlay("O05.choose","A");p.playNote(0,0,"first","private note");p.plan();
 const saved=before();
 p.visitMenu();see("Compare two helper sheets");p.sheetExample();
 see("Fictional example");see("F043.long · A · Spell");absent("private note");absent("Edit observer");
 assert.equal((app.innerHTML.match(/<b>Different<\/b>/g)||[]).length,2);
 p.sheetStart("B","F043.long",1);see("Observer 1");see("Final e");absent("Vowel sound");
 p.sheetSet(1,0,0,0,"Paper");p.sheetSet(1,0,0,1,"Previously seen");p.sheetSet(1,0,0,2,"Known word");
 p.sheetSet(1,0,0,3,"Changed");p.sheetSet(1,0,0,4,"With support");p.sheetSet(1,0,0,4,"<invalid>");
 p.sheetMenu();see("Review 2 · F043.long · B · Spell · Resume");p.sheetResume(1);
 see('value="Paper" selected');absent("<invalid>");p.sheetFinish(1,0);see("Change sheets");absent("Previously seen");
 p.sheetReport(1);absent("Compare the records");
 p.sheetEntry(1,1);absent('value="Paper" selected');p.sheetSet(1,0,0,0,"Speech");
 p.sheetSet(1,1,0,0,"Paper");p.sheetSet(1,1,0,1,"Previously seen");p.sheetSet(1,1,0,3,"Observed");p.sheetFinish(1,1);
 see("<td>Paper</td><td>Paper</td><td><b>Same</b>");
 see("<td>Previously seen</td><td>Previously seen</td><td><b>Same</b><br>Set aside");
 see("<td>Known word</td><td>Open</td><td><b>Open</b>");
 see("<td>Changed</td><td>Observed</td><td><b>Different</b>");see("neither sheet has a label");
 p.sheetEntry(1,1);p.sheetSet(1,1,0,3,"Changed");p.sheetFinish(1,1);absent("<b>Different</b>");
 p.sheetStart("A","F123.fieldSteady",0);see("Second word stress");see("Build a related word");
 absent("private note");absent("emotional");p.sheetSet(2,0,0,4,"Skipped");p.sheetFinish(2,0);
 p.sheetEntry(2,1);p.sheetSet(2,1,0,4,"Skipped");p.sheetFinish(2,1);
 see("<td>Skipped</td><td>Skipped</td><td><b>Same</b><br>Set aside");absent("Practice ·");
 p.plan();assert.equal(before(),saved);
 p.edgePreview("F043.long","A","spell");see("Both unused");p.edgePreview("F043.long","B","spell");see("Later day, both unused");
 const clean=fresh();clean.sheetMenu();absent("Review this tab");
}
{
 const p=fresh();let n=0;
 const openSheets=(f,key,i)=>{
  see("blankSheets('"+f+"','"+key+"',"+i+")");
  p.blankSheets(f,key,i);
  see("Print both sheets");see(key+" · Form "+f);see("Visit code");see("Content revision");
  absent("My plan");absent("sheetSet(");absent("<mark>");absent("main beat ");absent('value="');
  const pages=Array.from(app.innerHTML.matchAll(/<article>(.*?)<\/article>/gs),m=>m[1]);
  assert.equal(pages.length,2);assert.equal(pages[0].replace("Observer 1","Observer 2"),pages[1]);
  const rows=Array.from(pages[0].matchAll(/<tr><th scope="row">(.*?)<\/th>/g),m=>m[1]);
  const codes=html=>Array.from(html.matchAll(/<span><b>(\d+)<\/b> (.*?)<\/span>/g),m=>m[1]+" · "+m[2]);
  p.sheetStart(f,key,i);
  const entries=Array.from(app.innerHTML.matchAll(/<label>([^<]+)<select[^>]+>(.*?)<\/select>/g));
  const turns=pages[0].includes("Second turn")?2:1;
  assert.ok(rows.length);assert.equal(entries.length,rows.length*turns);
  entries.forEach(([,name,options],index)=>{
   const row=rows[index%rows.length];
   assert.equal(row.split("<")[0],name);
   const labels=Array.from(options.matchAll(/<option [^>]*>([^<]*)<\/option>/g),m=>m[1]);
   assert.ok(labels.length>1);
   assert.deepEqual(labels,["Open",...codes(b.focus.secondary[key]?pages[0]:row)]);
  });
 };
 const tasks={"O01.detail":1,"O05.choose":1,"O09.two":1,LM:12,F001:2,"F014.start":2,"F043.long":2,"F088.closed":2,
  "F094.ar":2,"F110.re":2,"F113.inter":2,"F116.ion":2,"F121.hydro":1,"F123.fieldSteady":1};
 for(const f of ["A","B"])for(const [key,total] of Object.entries(tasks)){
  for(let i=0;i<total;i++){
   p.sheetMenu(f,key);see('value="'+key+'" selected');
   see("sheetStart('"+f+"','"+key+"',"+i+")");
   openSheets(f,key,i);see("Observer 1");see(key+" · "+f);
   if(key==="LM"){see(i<6?"lowercase":"uppercase");absent("Second turn")}
   if(key==="F094.ar")(i===0?see:absent)("Local vowel");
   if(["F110.re","F113.inter","F116.ion"].includes(key)){
    see("Meaning in this text");see("Family connection");
    (i===0?see:absent)("Pronunciation");
   }
   if(key==="F121.hydro"){see("Whole-word reading");absent("Build a related word")}
   p.sheetFinish(n,0);p.sheetEntry(n,1);see("Observer 2");p.sheetFinish(n,1);see("neither sheet has a label");
   absent("<b>Same</b>");absent("<b>Different</b>");n++;
  }
 }
 assert.equal(n,66);
 for(const key of Object.keys(b.focus.secondary).filter(k=>!tasks[k]))for(const f of ["A","B"]){
  p.sheetMenu(f,key);see("sheetStart('"+f+"','"+key+"',0)");openSheets(f,key,0);
  const record=b.focus.secondary[key].forms[f];
  if(record.reading_beats){see("First word stress");see("Second word reading");absent("Target letters in reading")}
  else{see("Target letters in reading");see("Other word part");absent("First word stress")}
  absent(record.note);absent("main beat ");absent("<mark>");
  p.sheetFinish(n,0);p.sheetEntry(n,1);p.sheetFinish(n,1);see("neither sheet has a label");n++;
 }
 assert.equal(n,114);p.sheetMenu();p.sheetStart("C","F001",0);p.sheetStart("A","F001",2);p.sheetStart("A","F123.unknown",0);
 absent("Review 115");
}
console.log("OK: 114 observer comparisons, open tasks, held labels, disagreements, independent entry, corrections and session isolation");
// Five records for one field. Neither blank labels nor a worked example are matches.
{
 const p=fresh();
 p.beginPlay("O05.choose","A");p.playNote(0,0,"first","hidden response");p.plan();
 const plan=app.innerHTML;
 p.sheetExample();p.sheetAgreement();see("Examples excluded · 1");absent("Print agreement");absent("hidden response");
 const first=app.innerHTML;
 p.blankSheets("C","F001",0);p.blankSheets("B","LM",12);p.blankSheets("A","F122.unknown",0);
 p.includeSheets(0,true);p.includeSheets("0",true);p.includeSheets(-1,true);assert.equal(app.innerHTML,first);
 let next=1;
 function record(f,key,i,fields){
  const n=next++;p.sheetStart(f,key,i);
  for(const observer of [0,1]){
   if(observer)p.sheetEntry(n,observer);
   for(const [turn,j,a,b] of fields)p.sheetSet(n,observer,turn,j,observer?b:a);
   p.sheetFinish(n,observer);
  }
  p.includeSheets(n,true);
 }
 const spell=(...fields)=>record("A","F043.long",1,fields);
 spell([0,4,"Observed","Observed"],[1,4,"Changed","Changed"],[0,6,"Skipped","Skipped"]);
 spell([0,4,"With support","Changed"],[0,6,"With support","Access or motor barrier"]);
 spell([0,4,"Unclear",""]);
 spell([0,4,"","Changed"]);
 spell([0,1,"Previously seen","Unused"]);
 p.includeSheets(1,true);p.includeSheets(4,"true");
 const counts=(field,row=0)=>{
  const rows=Array.from(app.innerHTML.matchAll(/<tr[^>]*><th scope="row">([^<]+)<\/th>(.*?)<\/tr>/g));
  const data=rows.filter(m=>m[1]===field)[row][2];
  return Array.from(data.matchAll(/<td [^>]*>([^<]+)<\/td>/g),m=>m[1]);
 };
 see("Included · 5");see("Examples excluded · 1");see("Review numbers · 2, 3, 4, 5, 6");
 assert.deepEqual(counts("Final e"),["1 / 2","1","1","1","1","2"]);
 assert.deepEqual(counts("Final e",1),["1 / 1","0","0","0","4","0"]);
 assert.deepEqual(counts("Observation"),["1 / 2","1","0","0","3","2"]);
 assert.deepEqual(counts("Prior exposure"),["0 / 1","1","0","0","4","1"]);
 assert.deepEqual(counts("Response mode"),["No pair","0","0","0","5","0"]);
 see("Final e (different, set aside)");see("Observation (same, set aside)");absent("Fictional example");
 p.sheetEntry(2,1);p.sheetAgreement();see("Paused · 1");see("Included · 4");absent("Include Review 3");
 p.includeSheets(2,true);p.sheetAgreement();see("Included · 4");
 p.sheetResume(2);p.sheetSet(2,1,0,4,"With support");p.sheetFinish(2,1);p.sheetAgreement();
 see("Unselected · 1");p.includeSheets(2,true);assert.deepEqual(counts("Final e"),["2 / 2","0","1","1","1","2"]);
 p.includeSheets(2,false);assert.deepEqual(counts("Final e"),["1 / 1","0","1","1","1","1"]);
 record("B","F043.long",1,[]);record("A","F043.long",0,[]);
 record("A","LM",0,[]);record("A","LM",6,[]);record("A","LM",1,[]);
 record("A","O05.choose",0,[[1,1,"Skipped","Skipped"]]);
 record("B","F123.fieldSteady",0,[[0,4,"Skipped","Skipped"],[0,5,"Independent","Independent"]]);
 see("F043.long · Form A · Spell");see("F043.long · Form B · Spell");see("F043.long · Form A · Read");
 see("Give the sound · lowercase");see("Give the sound · uppercase");see("Choose by sound · lowercase");
 assert.equal((app.innerHTML.match(/<article>/g)||[]).length,8);
 assert.deepEqual(counts("Support or skip",1),["1 / 1","0","0","0","0","1"]);
 assert.deepEqual(counts("Passage reading"),["1 / 1","0","0","0","0","1"]);
 assert.deepEqual(counts("Meaning"),["1 / 1","0","0","0","0","0"]);
 record("A","F094.ar",0,[[0,7,"Another familiar vowel","Another familiar vowel"]]);
 record("B","F116.ion",0,[[0,6,"Explained","Explained with help"],[0,7,"With help","With help"],[0,8,"Local variation","Local variation"]]);
 assert.deepEqual(counts("Local vowel"),["1 / 1","0","0","0","0","0"]);
 assert.deepEqual(counts("Meaning in this text"),["0 / 1","1","0","0","0","1"]);
 assert.deepEqual(counts("Family connection"),["1 / 1","0","0","0","0","1"]);
 assert.deepEqual(counts("Pronunciation"),["1 / 1","0","0","0","0","0"]);
 absent("hidden response");p.plan();assert.equal(app.innerHTML,plan);
 p.edgePreview("F043.long","A","spell");see("Both unused");
 fresh().sheetAgreement();see("No records selected");absent("Include Review");absent("Print agreement");
}
console.log("OK: 114 pairs of printable sheets, matching label numbers, separate tasks, open and held labels, edits and opt-in counts");
// Repeat the six-label journal scenario in tests/echo_subject_visits.gd.
for(const key of ["F121.hydro","F123.fieldSteady"]){
 const p=fresh();
 for(const f of ["A","B"]){
  const item=b.focus.secondary[key].forms[f];
  p.pilot(key,f);see(item.cue);
  p.pilotView(key,f,"words");item.read.forEach(see);absent(item.cue);absent(item.answer);
  p.pilotView(key,f,"text");see(item.passage);absent(item.question);absent(item.answer);
  p.pilotPause(key,f);absent(item.passage);absent(item.answer);
  p.pilot(key,f);["Independent","Rehearsal","Uncertain","Skipped","Needed support"].forEach((mark,i)=>p.pilotNote(key,f,i,mark));
  p.plan();see("Spelling · Independent");see("Whole-word reading · Rehearsal");see("Meaningful parts · Uncertain");
  see("Stress · Skipped");see("Passage reading · Needed support");see("Meaning · Open");absent("family choice");
  if(key==="F123.fieldSteady"){see("Build a related word · Open");see("First word stress · Open");see("Second word stress · Open")}
  else absent("Build a related word · Open");
 }
 assert.equal((app.innerHTML.match(/Passage reading · Needed support/g)||[]).length,2);
}
console.log("OK: both forms of both starting subjects reproduce the six shared game labels");
// First-visit shortcuts must use the existing private routes, even on a later day.
{
 const p=fresh();
 see("Plan a first visit");
 const pairs=["F001","F014.start","F043.long","F088.closed","F094.ar","F110.re","F113.inter","F116.ion"];
 for(const f of ["A","B"]){
  p.visitMenu(f);
  if(f==="B")see("Later visit only");
  for(const band of ["Preschool","K–1","Grades 2–3","Grades 4–5","Grades 6–8","Grades 9–12"])see(band);
  for(const k of ["O01.detail","O05.choose","O09.two"])see("beginPlay('"+k+"','"+f+"')");
  see("letterMenu('LM','"+f+"')");
  for(const k of ["F121.hydro","F123.fieldSteady"])see("pilot('"+k+"','"+f+"')");
  for(const k of pairs)for(const dir of ["read","spell"])
   see((k==="F001"?"earlyPreview":"edgePreview")+"('"+k+"','"+f+"','"+dir+"')");
  absent("Private preview");absent("Both unused");absent("Private key");absent("Helper word");
 }
 p.editHistory("read","seven","A");
 p.earlyPreview("F001","A","spell");see("History still open");
 p.beginEarly("F001","A","spell",true);p.plan();see("Check the missing mappings");
 p.beginEarly("F001","A","read",true);p.earlyMark(1,"target");p.plan();
 see("Keep the visit open");see("Not presented");absent("sip");
 p.earlyTurn(1,1);p.earlyMark(1,"target");p.plan();see("Map each sound to a counter");
 p.beginLetter("LM","A","sound","lower");p.earlyMark(2,"ok");p.plan();see("One letter observation");
 p.beginPlay("O05.choose","A");p.playNote(0,0,"help","Skipped");p.plan();absent("Optional play · no score");
 p.playNote(0,0,"first","<gesture>");p.plan();see("Optional play · no score");see("&lt;gesture&gt;");see("Card · O05.choose");
 absent("Observation record");absent("family choice");
}
{
 const paths={F014:"consonants",F043:"vowels",F088:"syllables",F094:"syllables",F110:"derivation",F113:"derivation",F116:"derivation"};
 for(const key of ["F014.start","F043.long","F088.closed","F094.ar","F110.re","F113.inter","F116.ion"]){
  const section=paths[key.slice(0,4)],card=b.focus[section].cards[key];
  for(const dir of ["read","spell"]){
   const p=fresh(),parts=card.fields?.[dir]||card.loci;
   assert.equal(card.modes[dir],"pair");
   for(const [n,f] of ["A","B"].entries()){
    p.edgePreview(key,f,dir);see(f==="A"?"Both unused · begin":"Later day, both unused · begin");
    p.edgeBegin(key,f,dir,true);
    for(const i of [0,1]){
     p.earlyTurn(n,i);
     if(section==="derivation")p.earlyNote(n,"familiarity","Known word");
     parts.forEach((part,j)=>p.edgePart(n,j,n===1&&j===0?"Changed":"Observed"));
     p.earlyMark(n,n===1?"target":"ok");
    }
    p.plan();const label=dir==="read"?"Read":"Spell";
    see(n===1?"Practice · "+label+(parts.length?" · "+parts[0]:""):"Optional transfer · "+label);
    absent("family choice");absent("Observation record");
   }
  }
 }
}
{
 const p=fresh(),key="F043.long";
 p.edgeBegin(key,"A","spell",true);
 for(const i of [0,1]){
  p.earlyTurn(0,i);
  ["Observed","Changed","Observed"].forEach((val,j)=>p.edgePart(0,j,val));p.earlyMark(0,"target");
 }
 p.plan();see("Card · F043.long");see("Practice · Spell · Final e");see("Cover the model");absent("Optional transfer");
 p.edgePart(0,0,"Changed");p.edgePart(0,1,"Observed");p.plan();see("No practice decision");absent("Practice · Spell");
 for(const [mark,reason] of [["help","Record the cue"],["access","accessible response"],["unfamiliar","spoken meaning first"],["skip","Respect the pause"],["unclear","local speech"]]){
  p.earlyMark(0,mark);p.plan();see(reason);absent("Practice · Spell");absent("Optional transfer");
 }
 p.edgeBegin(key,"A","read",true);p.earlyMark(1,"ok");p.plan();see("Guided practice only");absent("Optional transfer");
}
{
 const p=fresh(),key="F123.fieldSteady",sample=b.focus.secondary[key].forms.A;
 p.pilotNote(key,"A",4,"Needed support");p.plan();
 see("Card · "+key);see(sample.term);absent(sample.word);sample.read.forEach(absent);
 p.pilotNote(key,"A",0,"Skipped");p.plan();absent(sample.word);
 p.edgeBegin("F043.long","A","read",true);p.earlyMark(0,"unfamiliar");p.plan();
 see("Keep the visit open");see("spoken meaning first");absent("Optional transfer");
}
console.log("OK: first visits in six settings, 14 activities on both forms, private plans and evidence-specific next steps");
// Every lesson has a private starting point. Searching may not expose a word.
{
 const p=fresh();
 for(const lesson of [...c.oral,...c.letters,...c.lessons]){
  p.findFocus(lesson.id.toLowerCase());
  assert.ok(controls.found.innerHTML.includes("('"+lesson.id+"'"),lesson.id);
 }
 p.findFocus("  interregional ");assert.ok(controls.found.innerHTML.includes("F113.inter"));
 p.findFocus("overwater");assert.ok(controls.found.innerHTML.includes("edgePreview('F113.over','B','spell')"));
 p.findFocus("dented");assert.ok(controls.found.innerHTML.includes("F102.dictate','A','spell"));
 assert.ok(!controls.found.innerHTML.includes("F102.dictate','A','read"));
 p.edgePreview("F113.over","B","spell");see("both unused");
}
let derivationPaths=0;
for(const [key,card] of Object.entries(b.focus.derivation.cards)){
 const id=key.slice(0,4),lesson=b.focus.derivation.lessons[id];
 for(const [dir,mode] of Object.entries(card.modes))for(const f of "AB"){
  const p=fresh(),items=card.forms[f];
  p.focusMenu();see("Prefixes and word families");
  p.edgeMenu(id,f,dir);see("All 6 lessons");see(card.title);
  p.edgePreview(key,f,dir);see(lesson.model);
  if(mode==="context"){absent("unused · begin");see("Context practice only")}
  else see("unused · begin");
  p.edgeBegin(key,f,dir,true);
  for(const [i,x] of items.entries()){
   if(i)p.earlyTurn(0,i);
   see("PRIVATE");see("Helper word · "+x.word);see(x.gloss);see(x.link?"Related word · "+x.link:"No shorter family word required");
   see("Meaning in this text");see("Family connection");absent("Show short report");
   if(dir==="read"){
    see("Pronunciation");p.earlyBoard(0);see(">"+x.line+"</div>");
    absent("PRIVATE");absent("<mark>");absent("Related word");absent("One meaning");absent("Family connection");
    p.earlyCover(0);absent(x.line);p.earlyTurn(0);
   }else{p.earlyBoard(0);see("PRIVATE");see(x.line);absent("Show learner card");absent("Pronunciation")}
   p.earlyNote(0,"familiarity","Known word");p.earlyNote(0,"interpretation","Explained with help");
   p.earlyNote(0,"familyLink",x.link?"Related word given":"No useful split");
   p.earlyNote(0,"interpretation","not an option");
   card.fields[dir].forEach((field,j)=>{see(field);p.edgePart(0,j,j?"Observed":"Changed")});
   p.earlyMark(0,"target");
   if(!i){absent(lesson.model);p.plan();see("Partial visit");p.earlyTurn(0);see("Second turn")}
  }
  see(lesson.model);see(lesson.repair);p.plan();see("Browse prefixes and suffixes");
  see("Meaning in this text · Explained with help");absent("not an option");
  if(mode==="pair")see("Try focused practice · "+card.fields[dir][0]);else absent("Try focused practice");
  if(mode==="context")see("Context practice only");
  p.edgePreview(key,f,dir==="spell"?"read":"spell");see("Earlier encounter");absent("unused · begin");
  derivationPaths++;
 }
}
assert.equal(derivationPaths,128);
{
 const p=fresh();
 p.noteExtra({textContent:"Please seal the jar."});p.edgeBegin("F110.re","A","read",true);
 for(const i of [0,1]){
  p.earlyTurn(0,i);p.earlyBoard(0);p.earlyTurn(0);
  if(!i)see("Related word seen earlier");
  p.edgePart(0,0,"Observed");p.edgePart(0,1,"Observed");p.earlyMark(0,"ok");
  p.earlyNote(0,"familiarity",i?"Unfamiliar word":"Known word");
 }
 p.plan();see("Related word seen earlier · seal");see("Leave open");absent("Observed twice");
 p.earlyTurn(0,1);p.earlyNote(0,"familiarity","Known word");p.earlyNote(0,"rhythm","Local variation");
 p.plan();see("Leave open");p.earlyTurn(0,1);p.earlyNote(0,"rhythm","Familiar reading");
 p.plan();see("Observed twice");p.earlyTurn(0,1);p.earlyNote(0,"familiarity","Open");p.plan();see("Leave open");
 p.edgePreview("F110.re","B","spell");see("both unused");
}
console.log("OK: 163 lesson lookups, 128 derivation paths, familiarity, family links, meaning and context practice");
let endingPaths=0;
for(const [key,card] of Object.entries(b.focus.endings.cards)){
 const id=key.slice(0,4),lesson=b.focus.endings.lessons[id];
 for(const [dir,mode] of Object.entries(card.modes))for(const f of "AB"){
  const p=fresh(),items=card.forms[f];
  p.focusMenu();see("Word endings and contractions");
  p.edgeMenu(id,f,dir);see(card.title);see("All 8 lessons");
  p.edgePreview(key,f,dir);see(lesson.model);
  if(mode==="context"){absent("unused · begin");see("Context practice only")}
  else see("unused · begin");
  p.edgeBegin(key,f,dir,true);
  for(const [i,x] of items.entries()){
   p.earlyTurn(0,i);see("PRIVATE");see(" · "+(i+1)+" of "+items.length);
   see("Helper word · "+x.word);absent("Show short report");
   if(x.full){see("Full form · "+x.full+" · Missing letters · "+x.omitted);see("Reconstruction")}
   else{see("Base · "+x.stem);see(x.sound||x.change+" before "+x.part[2])}
   if(dir==="read"){
    p.earlyBoard(0);see(">"+x.line+"</div>");absent("PRIVATE");absent("<nav>");absent("Full form");absent("Base · ");absent("<mark>");
    p.earlyCover(0);absent(x.line);p.earlyTurn(0);
   }else{
    p.earlyBoard(0);see("PRIVATE");absent("Show learner card");
    see(x.full?x.line.replace(x.word,x.full):x.line);
   }
   card.fields[dir].forEach((field,j)=>{see(field);p.edgePart(0,j,j?"Observed":"Changed")});
   if(x.full)p.earlyNote(0,"ending","Keyboard barrier");
   if(x.change)p.earlyNote(0,"ending","Explained");
   p.earlyNote(0,"ending","not an option");
   p.earlyMark(0,"target");
   if(i<items.length-1){
    absent(lesson.model);see(i===0?"Second turn":"Third turn");
    if(i===0)absent("Third turn");
    p.plan();see("Partial visit");p.earlyTurn(0);
   }
  }
  see(lesson.model);absent("Show short report");p.plan();see("Browse endings");absent("not an option");
  if(mode==="pair")see("Try focused practice · "+card.fields[dir][0]);
  else absent("Try focused practice");
  if(mode==="context"){see("Context practice only");see("Reconstruction · Keyboard barrier")}
  if(id==="F104")see("Reason for the choice · Explained");
  p.edgePreview(key,f,dir);see("Earlier encounter");absent("unused · begin");
  endingPaths++;
 }
}
assert.equal(endingPaths,108);
{
 const p=fresh();
 p.noteExtra({textContent:"Dip the pen."});
 p.edgePreview("F104.double","B","spell");see("both unused · begin");
 p.edgeBegin("F104.double","B","spell",true);p.earlyMark(0,"ok");p.earlyTurn(0,1);
 see("Base seen earlier in this tab");absent("Practice only.");
 p.earlyMark(0,"ok");p.plan();see("Base seen earlier · dip");absent("Rehearsal only");
 p.edgeBegin("F102.review","A","spell",true);absent("Helper word");
 p.edgeBegin("F102.review","A","read",true);p.earlyMark(1,"ok");p.earlyTurn(1,1);
 p.plan();see("Partial visit");p.earlyTurn(1);see("2 of 3");see("Helper word · seeded");
 absent("Third turn");p.earlyMark(1,"skip");see("Third turn");p.earlyTurn(1,2);
 p.plan();p.earlyTurn(1);see("3 of 3");see("Helper word · plowed");
}
{
 const p=fresh();
 p.edgeBegin("F097.nouns","A","read",true);
 for(const i of [0,1]){
  p.earlyTurn(0,i);p.earlyNote(0,"ending","Local variant");
  for(const j of [0,1,2])p.edgePart(0,j,j===1?"Changed":"Observed");
  p.earlyMark(0,"target");
 }
 p.plan();see("Leave open");absent("Try focused practice");
 p.earlyTurn(0,0);p.earlyNote(0,"ending","/s/");
 p.earlyTurn(0,1);p.earlyNote(0,"ending","/z/");
 p.plan();see("Leave open");absent("Try focused practice");
 p.earlyTurn(0,0);p.earlyNote(0,"ending","/z/");
 p.plan();see("Try focused practice · Spoken ending");
 p.edgePreview("F097.nouns","A","spell");see("Earlier encounter");absent("unused · begin");
 p.edgeBegin("F099.review","A","read",true);
 for(const i of [0,1,2]){p.earlyTurn(1,i);p.earlyMark(1,"ok")}
 p.edgePreview("F099.dictate","A","spell");see("All three unused");
 p.edgePreview("F099.review","B","read");see("all three unused");
 p.edgeBegin("F108.meaning","A","read",true);p.earlyMark(2,"ok");p.earlyTurn(2,1);p.earlyMark(2,"ok");
 activate(p,"F108","read");see("This turn is rehearsal only.");
}
console.log("OK: 108 ending paths, separate mixed sets, local variants, contraction practice and private keys");
// Check both directions on every longer-word form. Reports are a separate observation.
let longerPaths=0;
for(const [key,card] of Object.entries(b.focus.syllables.cards)){
 const id=key.slice(0,4),lesson=b.focus.syllables.lessons[id];
 for(const [dir,mode] of Object.entries(card.modes))for(const f of "AB"){
  const p=fresh(),report=b.focus.syllables.reports[id][f];
  p.focusMenu();see("Syllables and longer words");
  p.edgeMenu(id,f,dir);see(card.title);see("All 7 lessons");
  p.edgePreview(key,f,dir);see("unused · begin");see(lesson.model);absent(report.line);
  p.edgeBegin(key,f,dir,true);
  for(const [i,x] of card.forms[f].entries()){
   if(i)p.earlyTurn(0,i);
   p.openReport(0);absent(report.line);
   see("PRIVATE");see("Helper word · "+x.word);see("Helper focus · "+x.part[1]);
   if(dir==="read"){
    p.earlyBoard(0);see(">"+x.word+"</div>");absent("PRIVATE");absent("<mark>");absent(x.cue);
    p.earlyCover(0);absent(x.word);p.earlyTurn(0);
    if(card.task==="divide"){
     see("First grouping");see("Second attempt");
     p.earlyNote(0,"detail","After the middle consonant");
     p.earlyNote(0,"repair","Independent repair");
     p.earlyNote(0,"repair","invalid change");
    }
   }else{p.earlyBoard(0);see("PRIVATE");see(x.cue);absent("Show learner card");absent("Second attempt")}
   card.fields[dir].forEach((part,j)=>{see(part);p.edgePart(0,j,j?"Observed":"Changed")});
   p.earlyMark(0,"target");
   if(!i){absent("Show short report");p.plan();see("Partial visit");absent(report.line)}
  }
  see(lesson.line);see(lesson.repair);
  if(dir==="read"){
   see("Show short report");absent(report.question);
   p.openReport(0);see(">"+report.line+"</div>");absent(report.question);absent(report.key);
   absent("PRIVATE");absent("<mark>");absent("<nav>");
   p.earlyCover(0);absent(report.line);p.earlyTurn(0);see(report.question);see(report.key);
   p.markReport(0,"reading","Self-corrected");p.markReport(0,"meaning","Explained with help");
   p.markReport(0,"meaning","invalid change");p.openReport(0);p.earlyCover(0);
  }else{p.openReport(0);absent(report.line);absent("Show short report")}
  p.plan();see("Browse longer words");absent("invalid change");
  if(mode==="pair")see("Try focused practice · "+card.fields[dir][0]);
  else absent("Try focused practice");
  if(dir==="read"){
   see("Short report · "+report.word+" · Shown again · Target reading · Self-corrected · Meaning · Explained with help");
   if(card.task==="divide"){see("First grouping · After the middle consonant");see("Second attempt · Independent repair")}
  }else absent("Short report · ");
  p.edgePreview(key,f,dir==="read"?"spell":"read");see("Earlier encounter");absent("unused · begin");
  longerPaths++;
 }
}
assert.equal(longerPaths,88);
{
 const p=fresh();
 for(const [n,id] of ["F093.ee","F093.ea"].entries()){
  p.edgeBegin(id,"A","read",true);p.earlyMark(n,"ok");p.earlyTurn(n,1);p.earlyMark(n,"help");
  if(n)see("Earlier encounter · rehearsal only");
  p.openReport(n);p.earlyCover(n);p.plan();absent("Try focused practice");
 }
 see("Short report · fleecy · Prior exposure");
 p.markReport(0,"reading","Self-corrected");p.markReport(0,"meaning","Explained");
 p.markReport(0,"meaning","Open");p.plan();
 see("Short report · fleecy · Target reading · Self-corrected · Meaning · Open");
 p.edgeBegin("F093.ee","B","read",true);p.earlyMark(2,"ok");p.earlyTurn(2,1);p.earlyMark(2,"ok");
 absent("Earlier encounter");p.openReport(2);p.earlyCover(2);p.plan();
 see("Short report · squeaky · Target reading · Open · Meaning · Open");
 activate(p,"F065","read");see("crew");see("This turn is rehearsal only.");
}
{
 const p=fresh();
 p.edgeBegin("F091.late","A","spell",true);
 for(let i=0;i<2;i++){
  p.earlyTurn(0,i);
  ["Observed","Changed","Observed"].forEach((v,j)=>p.edgePart(0,j,v));p.earlyMark(0,"target");
 }
 p.plan();see("Recheck the missing part");absent("Try focused practice");
}
console.log("OK: 88 longer-word paths, 14 reports, repair, cross-direction exposure, held decisions and private notes");

// Both forms and all permitted directions, including the three meaning-only contrasts.
let alternativePaths=0;
for(const [key,card] of Object.entries(b.focus.alternatives.cards)){
 const id=key.slice(0,4),lesson=b.focus.alternatives.lessons[id];
 for(const [dir,policy] of Object.entries(card.modes))for(const f of "AB"){
  const p=fresh(),pair=card.forms[f];
  p.focusMenu();see("Alternating vowels and r");
  p.edgeMenu(id,f,dir);see(card.title);see("All 9 lessons");see("'alternatives'");
  p.edgePreview(key,f,dir);see(card.watch);see(lesson.model);
  if(policy==="context"){see("Read in context");absent("unused · begin")}
  else see("unused · begin");
  p.edgeBegin(key,f,dir,true);
  for(const [i,x] of pair.entries()){
   if(i)p.earlyTurn(0,i);
   see("PRIVATE");see("Helper word · "+x.word);absent("Dictate a related word");
   if(x.related){p.openRelative(0);absent(x.related.cue)}
   if(x.meaning)see(x.meaning);
   if(dir==="read"){
    p.earlyBoard(0);see(">"+(x.line||x.word)+"</div>");
    absent("PRIVATE");absent("Helper word");absent("<mark>");absent("<nav>");
    if(x.meaning)absent(x.meaning);
    p.earlyCover(0);p.earlyTurn(0);
   }else{
    p.earlyBoard(0);see("PRIVATE");see(x.cue);absent("Show learner card");
   }
   card.fields[dir].forEach((part,j)=>{see(part);p.edgePart(0,j,j?"Observed":"Changed")});
   if(dir==="read"&&["family","rhotic"].includes(card.task))p.earlyNote(0,"detail","Another familiar vowel");
   if(dir==="read"&&card.task==="position")p.earlyNote(0,"detail","Pointed without naming");
   p.earlyMark(0,"target");
   if(x.related&&dir==="spell"){
    see("Dictate a related word");absent(x.related.cue);
    p.openRelative(0);see(x.related.cue);absent("Show learner card");
    p.markRelative(0,0,"Base retained");p.markRelative(0,1,"Changed");p.markRelative(0,1,"Unknown");
    p.plan();see("Same family only · "+x.related.word+" · Base retained · Ending · Changed");
    p.earlyTurn(0);see(x.related.cue);absent("Earlier encounter · rehearsal only");
   }else absent("Dictate a related word");
   if(!i){p.plan();absent("Try focused practice");if(policy!=="context")see("Partial visit")}
  }
  see(lesson.line);see(lesson.repair);p.edgePractice(0);see(lesson.line);absent("PRIVATE");
  p.plan();see("Browse alternating vowels");
  if(policy==="pair")see("Try focused practice · Vowel sound");
  else{
   absent("Try focused practice");
   see(({compare:"Compare separately",word:"Individual words only",context:"Meaning in context"})[policy]);
  }
  if(dir==="read"&&["family","rhotic"].includes(card.task))see("Local vowel · Another familiar vowel");
  if(dir==="read"&&card.task==="position")see("Team position · Pointed without naming");
  p.edgePreview(key,f,dir);see("Earlier encounter");absent("unused · begin");
  alternativePaths++;
 }
}
assert.equal(alternativePaths,116);
for(const [k,prior] of [["F076.short","head"],["F070.final","boys"],["F070.retained","toy"],["F084.air","pairs"]]){
 const p=fresh();p.noteExtra({textContent:prior});p.edgePreview(k,"A","read");see("Earlier encounter");absent("unused · begin");
 p.edgeBegin(k,"A","read",true);p.earlyMark(0,"target");p.earlyTurn(0,1);p.earlyMark(0,"target");p.plan();
 see("Rehearsal only");absent("Try focused practice");
}
{
 const p=fresh();p.lesson("F076");see("D31 · Compare the sentences");absent("Dictate read");
 p.lesson("F069");absent("noil");see("One dictionary word");
 activate(p,"F069","spell");see("cut of meat");p.markTurn("H");p.markTurn("H");see("Observation only");
 activate(p,"F081","read","B");p.markTurn("H");see("Both stress patterns");p.markTurn("H");see("Observation only");
}
{
 const p=fresh();p.edgeBegin("F084.air","B","spell",true);
 p.earlyMark(0,"ok");p.noteExtra({textContent:"stairs"});p.openRelative(0);see("Earlier encounter · rehearsal only");
 p.earlyTurn(0,1);p.markRelative(0,0,"Base retained");p.earlyMark(0,"ok");p.plan();
 see("Same family only · stairs · Open · Ending · Open · Prior exposure");absent("Base retained");
}
{
 const p=fresh();p.edgeBegin("F084.ear","A","spell",true);p.earlyMark(0,"skip");p.openRelative(0);absent("two bears");
 p.earlyTurn(0,1);p.earlyMark(0,"ok");p.earlyTurn(0,0);p.earlyMark(0,"ok");p.openRelative(0);absent("two bears");
}
{
 const p=fresh();p.prepareFamily("F077.great");p.edgeBegin("F076.read","A","read",true);
 p.earlyBoard(0);p.earlyNote(0,"detail","Present routine");p.earlyMark(0,"ok");
 p.earlyTurn(0,1);p.earlyNote(0,"detail","Completed event");p.earlyMark(0,"ok");
 p.plan();see("Time selected · Present routine");see("Time selected · Completed event");absent("Observed twice");
 p.reserveMenu();see("End reservation");absent("great");
}
console.log("OK: 116 alternating vowel and r paths, separate context, local speech, family and transfer records");

// Read, spell, explain and report local speech without merging the judgments.
let vowelPaths=0;
for(const [key,card] of Object.entries(b.focus.vowels.cards)){
 const id=key.split(".")[0],lesson=b.focus.vowels.lessons[id];
 for(const [dir,policy] of Object.entries(card.modes))for(const f of "AB"){
  const p=fresh();
  p.edgeMenu(id,f,dir);see("Long vowels and final e");see(card.title);
  if(card.after){
    p.edgePreview(key,f,dir);see("Check the reading first");absent("Private preview");
  }
  p.edgePreview(key,f,dir,true);see(card.watch);see(lesson.model);see(lesson.line);
  if(policy==="context")absent("unused · begin");else see("unused · begin");
  p.edgeBegin(key,f,dir,true,true);
  for(const [i,x] of card.forms[f].entries()){
   if(i)p.earlyTurn(0,i);
   see("PRIVATE");see("Helper word · "+x.word);
   if(x.explain)absent(x.explain);
   if(dir==="read"){
     p.earlyBoard(0);see(">"+(x.line||x.word)+"</div>");
     absent("<nav>");absent("<mark>");absent("Helper word");absent("PRIVATE");
     if(x.meaning)absent(x.meaning);
     p.earlyCover(0);absent("Helper word");p.earlyTurn(0);
   }else{
     see(x.cue);absent("Show learner card");absent("Local pronunciation");
     p.earlyBoard(0);see("PRIVATE");
   }
   card.fields[dir].forEach((part,j)=>{see(part);p.edgePart(0,j,j?"Observed":"Changed")});
   if(card.task==="reason")p.earlyNote(0,"detail",i?"Explained independently":"Pointed to the clue");
   if(card.task==="glide")p.earlyNote(0,"detail","No separate glide");
   p.earlyMark(0,"target");
   if(!i){
    absent("Show the transfer line");p.plan();absent("Try focused practice");
    if(policy!=="context")see("Partial visit");
   }
  }
  see(lesson.repair);
  if(card.task==="reason")for(const x of card.forms[f])see(x.explain);
  p.edgePractice(0);see(lesson.line);absent("PRIVATE");p.earlyCover(0);p.earlyTurn(0);
  p.earlyNote(0,"transfer","<assisted>");p.plan();see("After teaching · &lt;assisted&gt;");
  if(policy==="pair")see("Try focused practice · "+card.fields[dir][0]);
  else{
   absent("Try focused practice");see(({compare:"Compare separately",word:"Individual words only",
     context:"Meaning in context",label:"Invented labels only"})[policy]);
  }
  if(card.task==="reason"){see("Reason given · Pointed to the clue");see("Reason given · Explained independently")}
  if(card.task==="glide"&&dir==="read")see("Local pronunciation · No separate glide");
  else absent("Local pronunciation · No separate glide");
  p.edgePreview(key,f,dir,true);see("Earlier encounter");absent("unused · begin");
  p.reserveMenu();see("Reserve break");see("Reserve steak");see("Reserve great");
  vowelPaths++;
 }
}
for(const root of ["break","great","steak"]){
 const p=fresh();p.prepareFamily("F077."+root);absent(root);
 p.edgeBegin("F054.inside","B","read",true);p.earlyBoard(0);p.earlyMark(0,"ok");p.earlyTurn(0,1);p.earlyBoard(0);p.earlyMark(0,"ok");
 p.edgePractice(0);p.edgeBegin("F053.choice","A","spell",true);p.earlyMark(1,"ok");p.earlyTurn(1,1);p.earlyMark(1,"ok");
 p.reserveMenu();see("Teach just these two families");absent(root);see("End reservation");
 p.releaseFamily();see("Reserve "+root);p.prepareFamily("F077."+root);
 p.noteExtra({textContent:root+"s"});p.reserveMenu();see(root+" · already opened here");absent("Teach just these two families");
}
assert.equal(vowelPaths,166);
for(const [before,after,dir] of [["F044.long","F044.short","read"],["F045.switch","F045.meaning","spell"]]){
 const p=fresh();
 p.edgeBegin(before,"A","read",true);
 for(const i of [0,1]){
  p.earlyTurn(0,i);p.edgePart(0,0,"Observed");p.edgePart(0,1,"Observed");p.earlyMark(0,i?"help":"ok");
 }
 p.edgePreview(after,"A",dir);see("Check the reading first");
 p.earlyTurn(0,1);p.earlyMark(0,"ok");p.edgePreview(after,"A",dir);see("reading visit 1");
 p.edgeBegin(after,"A",dir,true);p.plan();see("Reading evidence · "+before);
 const q=fresh();q.edgeBegin(after,"A",dir,true);q.plan();see("Rehearsal only");
}
{
 const p=fresh();
 p.edgeBegin("F061.inside","A","read",true);
 for(const i of [0,1]){
  p.earlyTurn(0,i);p.edgePart(0,0,"Observed");p.edgePart(0,1,"Changed");p.earlyMark(0,"target");
 }
 p.plan();see("Check the surrounding letters separately");absent("Try focused practice");
 p.edgePreview("F061.inside","A","spell");see("Earlier encounter");absent("unused · begin");
 p.edgeBegin("F058.sign","A","read",true);p.earlyMark(1,"ok");p.earlyTurn(1,1);p.earlyMark(1,"ok");p.plan();
 see("Invented labels only");absent("Observed twice");
}
{
 const p=fresh();activate(p,"F057","read");see("Cereal has no written i");
 p.markTurn("H");p.markTurn("H");see("Observation only");absent("· Practice");
}
console.log("OK: 166 vowel paths, explanations, local variants, mixed dictation, protected ea families and reading links");
// Each consonant form is one pair in a chosen direction. Never award a second
// fresh result for the same words by switching from reading to spelling.
let edgePaths=0;
for(const [key,card] of Object.entries(b.focus.consonants.cards)){
 const id=key.split(".")[0],lesson=b.focus.consonants.lessons[id];
 for(const [dir,policy] of Object.entries(card.modes))for(const f of "AB"){
  const p=fresh();
  p.edgeMenu(id,f,dir);see(card.title);
  p.edgePreview(key,f,dir);see(card.watch);see(lesson.model);see(lesson.line);
  if(policy==="context")absent("both unused");else see("unused · begin");
  p.edgeBegin(key,f,dir,true);
  for(const [i,x] of card.forms[f].entries()){
   if(i)p.earlyTurn(0,1);
   see("PRIVATE");see("Helper word · "+x.word);
   if(x.meaning)see(x.meaning);
   if(dir==="read"){
    p.earlyBoard(0);see(">"+(x.line||x.word)+"</div>");absent("Helper focus");absent("PRIVATE");absent("<mark>");
    if(x.meaning)absent(x.meaning);
    p.earlyCover(0);absent("Helper word");p.earlyTurn(0);
   }else{
    see(x.cue);absent("Show learner card");p.earlyBoard(0);see("PRIVATE");
   }
   p.earlyNote(0,"note","<turn "+i+">");p.earlyNote(0,"mode","Speech");
   card.loci.forEach((part,j)=>{see(part);p.edgePart(0,j,j?"Observed":"Changed")});
   p.earlyMark(0,"target");
   if(!i){
    p.edgePractice(0);absent("Show the transfer line");p.plan();absent("Try focused practice");
    if(policy!=="context")see("Partial visit");
   }
  }
  see(lesson.repair);see("Show the transfer line");
  if(id==="F028"){
   const x=card.forms[f][1];
   for(const side of [0,1]){
    p.edgePractice(0,"isolate",side);see(">"+x.isolate[side]+"</div>");absent("Helper word");
    p.earlyCover(0);p.earlyTurn(0);
   }
  }
  p.edgePractice(0);see(lesson.line);absent("PRIVATE");absent("First response");p.earlyCover(0);p.earlyTurn(0);
  p.earlyNote(0,"transfer","<with help>");p.plan();see("&lt;turn 0&gt;");see("&lt;turn 1&gt;");see("After teaching · &lt;with help&gt;");
  if(policy==="pair")see("Try focused practice");
  else{absent("Try focused practice");see(policy==="context"?"Meaning in context":"Individual words only")}
  p.pickEarly(key);see("family choice");p.edgePreview(key,f,dir);see("Earlier encounter");absent("unused · begin");
  if(policy!=="context"){
   p.edgeBegin(key,f,dir==="read"?"spell":"read",true);
   p.earlyMark(1,"target");p.earlyTurn(1,1);p.earlyMark(1,"target");p.plan();see("Rehearsal only");
  }
  edgePaths++;
 }
}
assert.equal(edgePaths,302);
for(const [second,mark,result] of [
 [0,"target","Try focused practice · Vowel"],[1,"target","Leave open"],[2,"target","Leave open"],
 [0,"help","Leave open"],[0,"unclear","Leave open"],[0,"skip","Leave open"],[-1,"target","Leave open"]
]){
 const p=fresh();p.edgeBegin("F021.onk","B","spell",true);
 for(const [i,changed] of [0,second].entries()){
  if(i)p.earlyTurn(0,i);
  for(let j=0;j<3;j++)p.edgePart(0,j,changed===-1?"Open":j===changed?"Changed":"Observed");
  p.earlyMark(0,i?mark:"target");
 }
 p.plan();see(result);if(second!==0||mark!=="target")absent("Try focused practice");
}
{
 const p=fresh();
 p.edgeBegin("F026.mp","B","read",true);p.earlyMark(0,"ok");p.noteExtra({textContent:"damp"});
 p.earlyTurn(0,1);p.earlyBoard(0);p.earlyCover(0);p.earlyTurn(0);p.earlyMark(0,"ok");p.plan();
 see("Rehearsal only");absent("Observed twice");p.edgeMix("F021",true);see("pink · sunk · bank · honk");absent("PRIVATE");
 p.edgePreview("F021.onk","A","read");see("Earlier encounter");
 p.edgeMenu("F040","A","spell");absent("Two meanings of wind");
}
console.log("OK: 302 consonant and context paths, separate parts, read-only wind, transfer lines and direction changes");
// First steps keep case, movement, spelling, speech and prior exposure independent.
let letterTrials=0,firstWords=0;
for(const [id,card] of Object.entries(b.focus.first_steps.letters)){
 const p=fresh(),ch=id[1].toLowerCase();
 let n=0;
 p.letterMenu(id,"A");see(card.upper);see(card.lower);
 for(const f of "AB"){
  for(const casing of ["lower","upper"]){
   const cap=x=>casing==="upper"?x.toUpperCase():x;
   for(const act of ["find","pair","listen","name","sound","form"]){
    p.beginLetter(id,f,act,casing);see("PRIVATE");see(casing+"case");
    p.earlyNote(n,"note","<private>");p.earlyNote(n,"mode","Point or gaze");
    if(act==="form"){
     absent("Show learner card");p.earlyBoard(n);see("blank paper");
    }else{
     p.earlyBoard(n);absent("PRIVATE");absent("<nav>");absent("private");absent("Response");
     const print=app.innerHTML.split('pre-wrap">')[1].split("</div>")[0];
     if(act==="find"||act==="pair"){
       const rows=print.split("\n");
       if(act==="pair")assert.equal(rows.shift(),casing==="lower"?id[1]:ch);
       assert.equal(rows.length,1);
       assert.equal([...rows[0].replaceAll(" ","")].sort().join(""),[...cap(ch+card.foils)].sort().join(""));
     }else if(act==="listen"){
       const options=print.split("   ");
       assert.equal(new Set(options).size,3);
       assert.ok(options.includes(cap(id==="LQ"?"qu":ch)));
       if(id==="LC"||id==="LK")assert.ok(!options.includes(cap(ch==="c"?"k":"c")));
       assert.ok(!app.innerHTML.replace(/<[^>]*>/g," ").split(/\s+/).includes(card.anchors[f==="A"?0:1]));
     }else assert.equal(print,cap(id==="LQ"&&act==="sound"?"qu":ch));
     p.earlyCover(n);absent("private");p.earlyTurn(n);see("&lt;private&gt;");
    }
    p.earlyMark(n,act==="form"?"access":"ok");n++;letterTrials++;
   }
  }
  if(id==="LX"){
   p.beginLetter(id,f,"segment","lower");see("after the vowel");absent("Show learner card");p.earlyMark(n++,"other");letterTrials++;
  }
 }
 p.plan();see("Letter observation");see("Access or motor barrier");absent("Try focused practice");
}
for(const [id,card] of Object.entries(b.focus.first_steps.words)){
 for(const f of "AB")for(const dir of ["read","spell"]){
  const p=fresh();
  p.earlyPreview(id,f,dir);see("History still open");absent("unused · begin");
  p.editHistory(dir,id==="F001"?"seven":"all",f);
  p.earlyPreview(id,f,dir);see("unused · begin");p.beginEarly(id,f,dir,true);
  for(const [i,x] of card.forms[f][dir].entries()){
   p.earlyTurn(0,i);see("PRIVATE");see("of 2");
   if(dir==="read"){
    p.earlyBoard(0);see(">"+x+"</div>");absent("Helper word");absent("<nav>");p.earlyCover(0);p.earlyTurn(0);
   }else{
    absent("Show learner card");see(x.cue);p.earlyBoard(0);see("PRIVATE");
   }
   p.earlyMark(0,"target");firstWords++;
   if(!i){p.plan();see("Partial visit");absent("Try focused practice")}
  }
  p.plan();see("Try focused practice");absent("family choice");p.pickEarly(id);see("family choice");see(card.line);
  p.earlyPreview(id,f,dir);see("Already encountered here");absent("unused · begin");
  p.beginEarly(id,f,dir,true);p.earlyMark(1,"target");p.earlyTurn(1,1);p.earlyMark(1,"target");p.plan();see("Rehearsal only");
 }
}
{
 const p=fresh();p.editHistory("read","seven","A");p.earlyPreview("F001","A","spell");see("History still open");
 p.earlyPreview("F001","A","read");see("unused · begin");
 p.beginEarly("F001","A","read",true);p.earlyNote(0,"mode","Paper");p.earlyMark(0,"target");
 p.editHistory("read","clear","A");
 p.noteExtra({textContent:"sip"});p.earlyTurn(0,1);see("Practice only");p.earlyMark(0,"target");p.plan();
 see("Rehearsal only");see("History at start · m a s t i p n");absent("Try focused practice");
 p.editHistory("read","seven","B");p.beginEarly("F001","B","read",true);p.earlyMark(1,"target");
 p.earlyTurn(1,1);p.earlyMark(1,"other");p.plan();see("Leave open");absent("Try focused practice");
 p.beginEarly("F001","B","spell",true);p.earlyMark(2,"target");p.earlyTurn(2,1);p.earlyMark(2,"target");p.plan();see("Still open · m a s t i p n");
 p.beginPlay("O01.detail","A");p.playNote(0,0,"first","gesture");p.plan();see("gesture");see("Letters and first words");see("Prior exposure");
}
assert.equal(letterTrials,626);assert.equal(firstWords,64);
console.log("OK: 626 letter observations and 64 first words, direction histories, rehearsal, partial visits and privacy");
// Play offers descriptive notes for either invitation and never branches on accuracy.
let playTurns=0;
for(const [key,card] of Object.entries(b.focus.play_cards)){
 const p=fresh(),id=key.split(".")[0];
 p.playMenu();see(card.title);p.lesson(id);see(card.title);
 for(const [letter,pair] of Object.entries(card.forms)){
   const n=letter==="A"?0:1;
   p.playSheet(key,letter);see("PRIVATE PLAY SHEET");see(card.repair);see(card.transfer);
   for(const item of pair){see(item.ask);see(item.note)}
   p.beginPlay(key,letter);see(card.prepare);see(card.older);see(card.watch);
   for(const [i,item] of pair.entries()){
     p.playTurn(n,i);see(item.ask);see(item.note);see(card.model);see(card.together);
     absent("markTurn(");absent("Independent sample");absent("Same target needs help");
     if(item.ask!==pair[1-i].ask)absent(pair[1-i].ask);
     if(id!=="O01"){
       p.playBoard(n);see('onclick="coverPlay('+n+')"');absent(item.ask);absent("Helper note");absent(card.older);absent("playNote(");
       if(item.note.length>1)absent(item.note);else absent(">"+item.note+"<");
       absent("My plan");absent("<mark>");absent("Practice");
       if(item.lines){see(item.lines.join("<br>"));see(item.picture.symbol);absent("counter")}
       else if(item.pictures){for(const pic of item.pictures)see(pic.symbol);absent("correct")}
       else{see("0 counters");p.moveCounter(1);p.moveCounter(1);see("2 counters");
         p.moveCounter(-1);see("1 counter");p.moveCounter(0);see("0 counters")}
       p.coverPlay(n);see('onclick="playTurn('+n+')"');see("Hand the screen");absent(item.ask);absent("Helper note");
       p.playTurn(n);see(item.ask);see("Materials opened");
     }
     if(item.tiles){
       p.playBoard(n,true);absent(item.ask);absent(item.note);absent("markTurn");
       if(id==="O12"){
         const j=item.tiles.findIndex((l,q)=>l!==item.start[q]);
         p.moveTile(j);p.moveTile(item.tiles[j]);see('aria-pressed="true" onclick="moveTile('+j+')">'+item.tiles[j]);
       }else for(const tile of item.tiles)see("<span>"+tile+"</span>");
       p.coverPlay(n,true);absent(item.note);see("Finish with helper");
     }
     p.playTurn(n);
     p.playNote(n,i,"mode","Point or gaze");p.playNote(n,i,"help",i?"Modeled together":"Without an added cue");
     p.playNote(n,i,"first","sample-"+letter+i);p.playNote(n,i,"later","follow-"+letter+i);
     p.playNote(n,i,"help","Practice");p.playNote(n,i,"score","H");
     p.plan();see("Shared play notes");see("sample-"+letter+i);see("follow-"+letter+i);
     see(i?"Modeled together":"Without an added cue");absent("<b>Practice</b>");absent("family choice");
     if(!i)absent("sample-"+letter+"1");
     playTurns++;
   }
 }
 p.playTurn(0,0);see('value="sample-A0"');absent("sample-B0");absent("sample-A1");
 p.pickPlay(key);see("family choice");see(card.repair);p.pickPlay(key);absent("family choice");
}
assert.equal(playTurns,128);
const oral=fresh();
oral.beginPlay("O01.order","A");oral.playNote(0,0,"first",'<b>"cup" & book</b>');
oral.playNote(0,0,"help","Skipped");oral.plan();see("Skipped");see("&lt;b&gt;&quot;cup&quot; &amp; book&lt;/b&gt;");absent('<b>"cup"');
oral.playNote(0,0,"first","");oral.playNote(0,0,"help","Open");oral.plan();absent("Shared play notes");
oral.beginPlay("O12.start","A");oral.playBoard(1);oral.coverPlay(1);
oral.playTurn(1);oral.playNote(1,0,"first","m".repeat(180));oral.plan();see("m".repeat(160));absent("m".repeat(161));
console.log("OK: "+playTurns+" play invitations, private notes, materials, letter swaps and optional practice");
const win=fresh();
win.focusMenu(); see("Choose the exact skill");
win.findFocus("  CloSE ");assert.ok(controls.found.innerHTML.includes("F048.roles"));
assert.ok(controls.found.innerHTML.indexOf("F048.roles")<controls.found.innerHTML.indexOf("F089.join"));
win.findFocus("F034");assert.ok(controls.found.innerHTML.includes("F034.exception"));
win.findFocus("  ");assert.equal(controls.found.innerHTML,"");
win.teachFocus("F039.ture");see("Continue with F119");
win.filterList("Remember enough"); assert.ok(list.innerHTML.includes("F125"));
let count=0;
for(const [key,r] of Object.entries(b.focus.routes)){
  win.helperSheet(key); see("Form A"); see("Form B"); see(r.criterion); see("Print this sheet");
  if(r.forms.A.spell?.[0]?.source_word)see("Base or related word from memory");
  else absent("Base or related word from memory");
  for(const f of Object.values(r.forms))for(const prompts of Object.values(f)){
    for(const item of prompts){see(item.word); see(item.cue); if(item.answer)see(item.answer)}
  }
  win.teachFocus(key); see(r.teach); see(r.transfer);
  for(const [f,record] of Object.entries(r.forms)){
    for(const [dir,items] of Object.entries(record)){
      count++;
      const t=fresh();
      activate(t,key,dir,f,true);
      assert.equal(controls.notice.textContent,"");
      see(r.title); see(items[0].word);
      if(dir==="play"){
        see(items[1].word); t.markTurn("P"); see("Play"); absent("<b>Practice</b>");
        continue;
      }
      if(dir==="read"||dir==="meaning"){
        t.showWord(); see(items[0].word); absent("Private answer"); absent(items[0].cue);
        absent("markTurn"); absent(r.title);
        for(const opt of items[0].options||[])see(opt);
        for(const line of items[0].lines||[]){see(line);absent("<mark>");absent("Private key")}
        t.pauseCheck(); t.next(); absent("rehearsal only");
      }
      t.markTurn("H");
      if(r.kind==="recall"){
        see(f==="A"?"First word sample":"Later word recall"); see("revisit this word"); absent("<b>Practice</b>");
      }else if(r.kind==="application"){
        see("<b>Word practice only</b>"); absent("FOLLOW-UP"); absent("<b>Practice</b>");
        t.pin(key); see("family choice"); see(r.transfer);
      }else{
        see("FOLLOW-UP"); see(items[1].word); t.markTurn("H"); see("<b>Practice</b>"); see(r.transfer);
        if(dir==="meaning"){see("written choice");absent(" · read · ")}
        t.defer(key); absent(r.transfer); see("(H/H)");
      }
    }
  }
}
assert.equal(count,872);
let postCount=0;
for(const [key,r] of Object.entries(b.focus.routes)){
 for(const [letter,formData] of Object.entries(r.forms)){
  for(const [dir,items] of Object.entries(formData)){
   if(!items[0].focus_part)continue;
   const t=fresh();activate(t,key,dir,letter,true);
   for(const v of items){
    if(v.after)absent(v.after);
    if(dir==="read"){
     t.showWord();absent("<mark>");absent("After the attempt");if(v.after)absent(v.after);
     t.pauseCheck();t.next();
    }
    t.markTurn("H");
   }
   see("Review responses");t.reviewTurn(0);see("AFTER THE ATTEMPT");
   const root=/^F12[01]\./.test(key);
   see(dir==="spell"?"Target spelling":root?"Reading the word part":items[0].source_word?"Reading the target part":"Vowel or ending");
   if(root){see("Other word part");see("Part meaning");absent("First word stress")}
   if(items[0].stress){
     if(dir==="read"){see("First word stress");see("Second word stress");absent("Base spelling")}
     else{see("Base spelling");absent("First word stress")}
   }else if(items[0].source_word){
    see("from memory before revealing the comparison");
    see(key.startsWith("F118.")||["F111.bound","F117.voiced"].includes(key)?"Related word":"Base word");
    if(key.startsWith("F107."))see("Stress");
    if(["F103","F111","F114"].includes(key.split(".")[0]))see("Affix meaning");
    if(dir==="read")absent("Spelling change");
   }
   absent(dir==="read"?"Target spelling":"Vowel or ending");
   for(const [i,v] of items.entries()){
    const [left,part,right]=v.focus_part;
    absent("<mark>");if(v.after)absent(v.after);
    const box=controls["review-key-"+i]=container();t.revealReview(0,i);
    assert.ok(box.innerHTML.includes(left+"<mark>"+part+"</mark>"+right));
    if(v.after)assert.ok(box.innerHTML.includes(v.after));postCount++;
   }
  }
 }
}
assert.equal(postCount,532);
const wordChange=fresh();
activate(wordChange,"F106.past","spell");wordChange.markTurn("I");
wordChange.setup("F106","F106.keepIng");see("A related word was opened earlier");
absent("These items will count as rehearsal");absent("Compare with hurry.");
activate(wordChange,"F106.keepIng","read");absent("rehearsal only");
wordChange.markTurn("H");see("hurrying");absent("rehearsal only");
wordChange.markTurn("I");wordChange.plan();see("Check again");
wordChange.setup("F106","F106.past");see("These items will count as rehearsal");
activate(wordChange,"F106.plural","spell");wordChange.markTurn("I");wordChange.reviewTurn(2);
see("Spelling change");absent("Compare with penny.");
for(const field of [0,1,2,3])controls["review-0-"+field]={textContent:""};
wordChange.saveReview(2,0,0,"As expected");wordChange.saveReview(2,0,1,"Recovered");
wordChange.saveReview(2,0,2,"Needs practice");wordChange.saveReview(2,0,3,"Understood");
wordChange.plan();see("Base word · Recovered");see("Spelling change · Needs practice");
see("Word meaning · Understood");absent("<b>Practice</b>");
const review=fresh();
activate(review,"F087.family","read");review.markTurn("I");review.reviewTurn(0);
see("Stress");absent("Compare compose");absent("Target spelling");
for(const field of ["response",0,1,2])controls["review-0-"+field]={textContent:""};
review.saveReview(0,0,"response",'<b>"sample" & sound</b>');
review.saveReview(0,0,0,"Local variant");review.saveReview(0,0,1,"Natural");
review.saveReview(0,0,2,"Supplied");review.saveReview(0,0,1,"As expected");
assert.equal(controls["review-0-1"].textContent,"Natural");
review.plan();see("Stress · Natural");see("Word meaning · Supplied");absent("<b>Practice</b>");
absent('<b>"sample"');see("&lt;b&gt;&quot;sample&quot; &amp; sound&lt;/b&gt;");
review.reviewTurn(0);see('value="Natural" selected');
activate(review,"F087.family","spell");review.markTurn("H");review.reviewTurn(1);
absent("Compare compete");absent("Local variant");absent("Stress<br>");absent("&quot;sample&quot;");
review.revealReview(1,0);assert.match(controls["review-key-0"].innerHTML,/Compare compete/);
review.saveReview(1,0,"response","a".repeat(145));review.plan();see("a".repeat(120));absent("a".repeat(121));
review.saveReview(1,0,"response","");review.plan();absent("a".repeat(120));see("Stress · Natural");
const skipped=fresh();activate(skipped,"F085.here");skipped.markTurn("S");absent("Review responses");
const early=fresh();activate(early,"F096.le");early.markTurn("H");early.stop();
early.reviewTurn(0);absent("review-key-1");early.revealReview(0,0);
assert.match(controls["review-key-0"].innerHTML,/ank<mark>le<\/mark>/);
console.log("OK: "+postCount+" private reviews, separate domains and escaped tab-only notes");
let mixedCount=0;
const compare=(t,group,f,d,sheet=false)=>{
  t.mixedSetup(group); form.value=f; mode.value=d; t.beginMixed(group,sheet);
};
for(const [group,visit] of Object.entries(b.focus.mixed)){
  for(const f of ["A","B"])for(const d of ["spell","read"]){
    const t=fresh();
    compare(t,group,f,d,true); see("Print this sheet");
    const rows=visit[f].filter(key=>b.focus.routes[key].forms[f][d][0].source_word);
    assert.equal((app.innerHTML.match(/Base or related word from memory/g)||[]).length,rows.length);
    for(const key of visit[f]){
      for(const item of b.focus.routes[key].forms[f][d]){
        see(item.word);
        for(const line of item.lines||[])see(line);
      }
    }
    compare(t,group,f,d);
    const chosen=visit[f].find(key=>b.focus.routes[key].kind==="pattern");
    for(const [index,key] of visit[f].entries()){
      const r=b.focus.routes[key],pair=r.forms[f][d];
      see("Pattern "+(index+1)+" of "+visit[f].length);see(r.title);see(pair[0].word);
      absent("rehearsal only");
      if(r.kind==="application"){
        see("Word practice only");t.markTurn(index===0&&!chosen?"H":"I");
      }else if(key===chosen){
        t.markTurn("H");see("FOLLOW-UP");see(pair[1].word);t.markTurn("H");
        if(index+1<visit[f].length){see("Time for a break");t.next()}
      }else{
        t.markTurn("H");see(pair[1].word);t.markTurn("O");
      }
    }
    if(chosen)see(b.focus.routes[chosen].transfer);
    if(visit[f].filter(key=>b.focus.routes[key].kind==="pattern").length>1)see("H/O");
    assert.equal(app.innerHTML.split("<b>Practice</b>").length-1,chosen?1:0);
    for(const key of visit[f])if(key!==chosen)absent(b.focus.routes[key].transfer);
    activate(t,visit[f][0],d,f);see("rehearsal only");t.markTurn("I");see("<b>Rehearsal</b>");
    mixedCount++;
  }
}
assert.equal(mixedCount,224);
for(const root of ["break","great","steak"]){
 for(const dir of ["read","spell"]){
  const t=fresh(),key="F077."+root;
  t.reserveMenu(); see("Reserve "+root);
  t.prepareFamily(key);see("Teach just these two families");absent(root);
  for(const other of b.focus.mixed["F077.families"].A)if(other!==key)see(b.focus.routes[other].teach);
  controls.unseen={checked:false};t.beginFamily(dir);
  assert.match(controls.notice.textContent,/Confirm the teaching/);absent(root);
  controls.unseen.checked=true;t.beginFamily(dir);see("First attempt on the reserved family");see("<mark>"+root+"</mark>");
  if(dir==="read"){
    t.showWord();see('class="word">'+root);absent("First attempt");absent("family");absent("<mark>");
    t.pauseCheck();see("Pause here");t.next();absent("rehearsal only");
  }else see(b.focus.routes[key].forms.A.spell[0].cue);
  t.markTurn("H");see("Reserved family sample");absent("FOLLOW-UP");absent("<b>Practice</b>");
  t.prepareFamily(key);see(root+" · already opened here");absent("Teach just these");
  activate(t,key,"spell");see("rehearsal only");
 }
}
for(const [root,open] of [
  ["great",t=>t.reviewCard("F052")],["steak",t=>t.lesson("F077")],
  ["break",t=>t.lesson("F052")],["break",t=>t.pin("F123")],
  ["steak",t=>activate(t,"F077.steak","read","B")],
  ["great",t=>t.teachFocus("F077.great")]
]){
 const t=fresh();open(t);t.prepareFamily("F077."+root);
 see(root+" · already opened here");absent("Teach just these");
}
for(const mark of ["I","R","O","S"]){
 const t=fresh();t.prepareFamily("F077.steak");controls.unseen.checked=true;t.beginFamily("read");
 t.markTurn(mark);see(mark==="R"?"Rehearsal":mark==="S"?"Skipped":"Reserved family sample");absent("<b>Practice</b>");
}
const memory=fresh();
activate(memory,"F075.through","both");assert.match(controls.notice.textContent,/one direction/);
activate(memory,"F067.youth","spell","B");assert.match(controls.notice.textContent,/later visit/);
activate(memory,"F038.quiet","read");see("through");memory.markTurn("I");
memory.setup("F075","F075.through");see("Already opened in this tab");
activate(memory,"F075.through","spell");see("rehearsal only");memory.markTurn("I");see("<b>Rehearsal</b>");
const contextual=fresh();
activate(contextual,"F041.doll","read");contextual.showWord();see("The doll cost a dollar.");
contextual.pauseCheck();contextual.next();contextual.markTurn("I");
activate(contextual,"F041.doll","spell");see("rehearsal only");contextual.markTurn("H");see("<b>Rehearsal</b>");
const close=fresh();
compare(close,"F007.all","A","both");assert.match(controls.notice.textContent,/one direction/);
compare(close,"F007.all","A","read");close.markTurn("H");close.stop();see("Check again");absent("<b>Practice</b>");
const exposed=fresh();
controls["focus-F034"]={value:"observe"};
activate(exposed,"F034","read");exposed.markTurn("H");exposed.markTurn("H");
exposed.setup("F032","F032.geVowel");see("Form A · spell · stage");see("Form B · spell · age");
exposed.mixedSetup("F032.end");see("Already opened in this tab");
exposed.setup("F034","F034.soft");absent("Already opened in this tab");
controls["prior-F032"]=container();
exposed.refreshPrior({id:"focus-F032",value:"F032.geVowel"});assert.match(controls["prior-F032"].innerHTML,/stage/);
exposed.refreshPrior({id:"focus-F032",value:"F032.dge"});assert.equal(controls["prior-F032"].innerHTML,"");
activate(exposed,"F032.geVowel","spell");see("cage");exposed.markTurn("H");see("stage");see("rehearsal only");
exposed.markTurn("H");see("<b>Rehearsal</b>");see("H/R");absent("<b>Practice</b>");
for(const id of Object.keys(b.focus.review_cards).filter(id=>!b.focus.review_only.includes(id))){
  const t=fresh();
  controls["focus-"+id]={value:"observe"};activate(t,id,"spell");see("Observation only");
  t.markTurn("H");t.markTurn("H");see("<b>Observation only</b>");absent("<b>Practice</b>");
  t.reviewCard(id);see(b.focus.review_cards[id].apply);
}
for(const id of b.focus.review_only){
  for(const d of ["spell","read"]){
    const t=fresh();
    activate(t,id,d); see("Observation only"); t.markTurn("H"); t.markTurn("H");
    see("<b>Observation only</b>"); absent("<b>Practice</b>"); see("Choose practice");
    t.pin(id); see("family choice");
    const card=b.focus.review_cards[id];
    see(card.apply); t.reviewCard(id); see(card.look); see(card.teach); see(card.apply);
  }
}
let secondaryCount=0,linkedCount=0;
for(const [key,route] of Object.entries(b.focus.routes)){
 if(!route.transfer_card)continue;
 assert.ok(!b.focus.routes[route.transfer_card]);
 for(const f of ["A","B"]){
  const t=fresh(),card=b.focus.secondary[route.transfer_card],v=card.forms[f];
  activate(t,key,"read",f);t.showWord();absent("Compare with");absent(v.term);
  t.pauseCheck();t.next();t.markTurn("I");see("Try a subject passage");
  see("pilot('"+route.transfer_card+"','"+f+"')");absent(v.passage);
  t.pilot(route.transfer_card,f);see("Open the focused check");see(v.build);absent(v.example);
  const keyBox=controls["build-key"]=container();
  t.revealBuild(route.transfer_card,f);assert.ok(keyBox.innerHTML.includes(v.example));
  t.pilotNote(route.transfer_card,f,6,"Needed support");t.pilotNote(route.transfer_card,f,7,"Independent");
  t.pilotNote(route.transfer_card,f,8,"Uncertain");t.plan();
  see("Build a related word · Needed support");see("Meaning · Open");absent("<b>Practice</b>");absent("family choice");
  if(v.read.length===2){see("First word stress · Independent");see("Second word stress · Uncertain")}
  else{see("Other word part · Independent");absent("Second word stress")}
  t.pilot(route.transfer_card,f==="A"?"B":"A");absent("selected>Needed support");
  t.pilotView(route.transfer_card,f,"text");absent(v.build);absent(v.example);absent(v.question);
  t.pilotView(route.transfer_card,f,"words");absent(v.build);absent(v.example);absent(v.note);
  linkedCount++;
 }
}
assert.equal(linkedCount,28);
// Helper reading references stay behind a closed disclosure. A note on just one
// displayed word does not supply its neighbour or fill broader evidence.
{
 const p=fresh();p.pilotMenu();see("Compare subject sheets");
 p.pilot("F122.fieldShift","B");see("practicality · main beat 3");see("practical · main beat 1");
 p.pilotNote("F122.fieldShift","B",9,"Independent");p.pilotNote("F122.fieldShift","B",10,"Skipped");p.plan();
 see("<p>practicality</p>");absent("practicality · practical");see("Whole-word reading · Open");
 see("First word reading · Independent");see("First word stress · Open");see("Second word reading · Skipped");
 p.pilot("F122.fieldShift","B");see("Previously opened here · practicality");absent("Previously opened here · practicality, practical");
 p.pilotNote("F122.fieldShift","B",9,"Open");p.pilotNote("F122.fieldShift","B",10,"Open");p.plan();absent("Secondary reading observations");
 p.pilot("F120.port","B");see("trans<mark>port</mark>er");
 p.pilotNote("F120.port","B",6,"Needed support");p.pilotNote("F120.port","B",7,"Independent");p.plan();
 see("Other word part · Needed support");see("Target letters in reading · Independent");see("Meaningful parts · Open");
 absent("family choice");absent("<b>Practice</b>");
}
for(const [key,r] of Object.entries(b.focus.secondary)){
  for(const [f,v] of Object.entries(r.forms)){
    const t=fresh(); t.pilotMenu(); see(r.title);
    t.pilot(key,f); see(v.cue); see(v.note); see(v.answer); see(v.question);
    see('<details class="review"><summary>Private reading key');absent("<details open");
    if(v.reading_parts){
      const [a,m,z]=v.reading_parts;assert.equal(a+m+z,v.read[0]);see(a+"<mark>"+m+"</mark>"+z);
      see("Other word part");see("Target letters in reading");absent("Second word reading");
    }else{
      v.read.forEach((word,i)=>see(word+" · main beat "+v.reading_beats[i]));
      see("First word reading");see("Second word reading");see("First word stress");see("Second word stress");
    }
    t.pilotView(key,f,"words"); v.read.forEach(see); absent(v.cue); absent(v.answer); absent(v.passage); absent(r.title);
    absent("Private reading key");absent("main beat ");absent("<mark>");absent(v.note);
    t.pilotPause(key,f); absent(v.answer);t.pilot(key,f);see("Previously opened");
    t.pilotView(key,f,"text");see(v.passage);absent(v.note);absent(v.answer);absent(v.question);absent(r.title);
    t.pilot(key,f); t.pilotNote(key,f,0,"Independent");t.pilotNote(key,f,5,"Needed support");t.plan();
    see("Spelling · Independent");see("Meaning · Needed support");see("Stress · Open");
    absent("family choice");absent("<b>Practice</b>");absent(r.transfer);
    t.pin(key);see(r.transfer);see("family choice");
    t.removeGoal(key);absent(r.transfer);see("Meaning · Needed support");
    t.pilotNote(key,f,0,"Open");t.pilotNote(key,f,5,"Open");t.plan();absent("Secondary reading observations");
    secondaryCount++;
  }
}
assert.equal(secondaryCount,52);
console.log("OK: 52 secondary visits including 28 linked transfers with separate word production and private keys");
const split=fresh();
activate(split,"F073.aw"); split.markTurn("H"); split.markTurn("O");
activate(split,"F073.au"); split.markTurn("H"); split.markTurn("I");
absent("<b>Practice</b>"); see("H/O"); see("H/I");
activate(split,"F073.au","spell"); split.markTurn("H"); split.markTurn("H"); see("<b>Practice</b>");
see(b.focus.routes["F073.au"].transfer); absent(b.focus.routes["F073.aw"].transfer);
activate(split,"F073.au","spell"); see("rehearsal only"); split.markTurn("H"); see("<b>Rehearsal</b>");
const partial=fresh();
activate(partial,"F089.join"); partial.markTurn("H"); partial.markTurn("C"); see("Check a part separately"); absent("<b>Practice</b>");
activate(partial,"F109.one","meaning"); partial.markTurn("H"); partial.markTurn("M"); see("Check meaning separately"); absent("<b>Practice</b>");
activate(partial,"F016.initial"); partial.markTurn("H"); partial.stop(); see("Check again"); absent("<b>Practice</b>");
activate(partial,"F016.final"); partial.markTurn("S"); see("<b>Skipped</b>");
const word=fresh();
activate(word,"F124.said","both"); assert.match(controls.notice.textContent,/one direction/);
activate(word,"F124.said","spell","B"); assert.match(controls.notice.textContent,/later visit/);
activate(word,"F124.said","spell"); word.markTurn("I"); see("First word sample · independent");
activate(word,"F124.said","read","B",true); word.markTurn("I"); see("Rehearsal"); absent("Later word recall");
activate(word,"F124.some","read"); word.markTurn("H"); see("revisit this word");
word.pin("F124.some"); see("family choice"); see(b.focus.routes["F124.some"].transfer);
word.teachFocus("F125.friend"); activate(word,"F125.friend"); see("rehearsal only");
console.log("OK: "+count+" focused paths, "+mixedCount+" mixed visits, 42 teaching cards, protected keys, exposure and separate choices");
