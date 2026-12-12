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
    for(const [,action] of html.matchAll(/onclick="([^"]*)"/g))new vm.Script(action);
    this.content=html;
  }
});
const app=container(), list=container(), form={value:"A"}, mode={value:"both"};
let ids=[];
const controls={app,list,form,mode,notice:{textContent:""}};
const document={getElementById:id=>controls[id],querySelectorAll:()=>ids.map(value=>({value}))};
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
const win=fresh();
win.focusMenu(); see("Choose the exact skill");
win.filterList("Remember enough"); assert.ok(list.innerHTML.includes("F125"));
let count=0;
for(const [key,r] of Object.entries(b.focus.routes)){
  win.helperSheet(key); see("Form A"); see("Form B"); see(r.criterion); see("Print this sheet");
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
        t.pauseCheck(); t.next(); absent("rehearsal only");
      }
      t.markTurn("H");
      if(r.kind==="recall"){
        see(f==="A"?"First word sample":"Later word recall"); see("revisit this word"); absent("<b>Practice</b>");
      }else{
        see("FOLLOW-UP"); see(items[1].word); t.markTurn("H"); see("<b>Practice</b>"); see(r.transfer);
        if(dir==="meaning"){see("written choice");absent(" · read · ")}
        t.defer(key); absent(r.transfer); see("(H/H)");
      }
    }
  }
}
assert.equal(count,104);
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
console.log("OK: 104 focused form/direction paths, 84 observation-only paths, protected keys, partial evidence, later visits and separate practice choices");
