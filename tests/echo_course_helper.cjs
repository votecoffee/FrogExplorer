// Run the exact offline helper script against a DOM stub, with no browser dependencies.
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");
if (!process.argv[2]) throw Error("Supply the HTML file built by scripts/echo_course.py --html");
const file = fs.readFileSync(process.argv[2],"utf8");
const code = file.split("<script>")[1].split("</script>")[0];
const app={innerHTML:""}, list={innerHTML:""}, form={value:"A"}, mode={value:"both"};
let ids=[];
const document={getElementById:id=>({app,list,form,mode})[id],querySelectorAll:()=>ids.map(value=>({value}))};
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
