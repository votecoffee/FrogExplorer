// The caller owns this practice record. Never write to the game or the placement forms.
function createVisitModel(prompts,alternatives,patterns,partners){
 const waits=[1,3,7,14,30];
 const labels={alone:"Spelled alone",help:"Needed help",miss:"Missed",skip:"Skipped"};
 const format="echo-valley-spelling-visits-v1";
 const combined="echo-valley-spelling-visits-v2";
 const withPractice="echo-valley-spelling-visits-v3";

 // Dates are local calendar days. Shift them in UTC to avoid daylight saving changes.
 function nextDate(row){
  if(!row.step||row.step>waits.length)return "";
  const date=new Date(row.date+"T00:00:00Z");
  date.setUTCDate(date.getUTCDate()+waits[row.step-1]);
  return date.toISOString().slice(0,10);
 }
 function add(rows,words){
  const seen=new Set(rows.map(r=>r.word)),result=rows.slice();
  for(const word of words){
   if(!prompts.has(word)||seen.has(word))continue;
   result.push({word,mark:"new",date:"",step:0});
   seen.add(word);
  }
  return result;
 }
 function agenda(rows,day){
  const due=[],waiting=[],ready=[],done=[];
  for(const row of rows){
   if(row.step>waits.length)done.push(row);
   else if(!row.step)ready.push(row);
   else if(nextDate(row)<=day)due.push(row);
   else waiting.push(row);
  }
  const byDate=(a,b)=>nextDate(a).localeCompare(nextDate(b));
  // Stable sorting preserves list order on the same date. A miss goes to the back.
  return {ready:due.sort(byDate).concat(ready),waiting:waiting.sort(byDate),done};
 }
 function selection(ready,retry){
  return retry?ready.filter(r=>r.word===retry&&(r.mark==="help"||r.mark==="miss")):ready.slice(0,8);
 }
 function record(rows,marks,day,retry=""){
  const eligible=new Set(selection(agenda(rows,day).ready,retry).map(r=>r.word));
  for(const [word,mark] of marks){
   if(!eligible.has(word)||!Object.hasOwn(labels,mark))throw Error("Check the current visit before saving.");
  }
  const result=rows.filter(row=>!marks.has(row.word));
  for(const {word,step} of rows){
   const mark=marks.get(word);
   if(mark)result.push({word,mark,date:day,step:mark==="alone"?step+1:0});
  }
  return result;
 }
 function encode(rows,checks,shown){
  // Keep the earlier formats when a file has no practice history.
  const book=shown?.size?{format:withPractice,rows,checks:Object.fromEntries(checks||[]),shown:[...shown]}:
   checks?.size?{format:combined,rows,checks:Object.fromEntries(checks)}:{format,rows};
  return JSON.stringify(book,null,2)+"\n";
 }
 function validDate(date,day){
  return typeof date==="string"&&/^\d{4}-\d{2}-\d{2}$/.test(date)&&date<=day&&date>="0001-01-01"&&
   Number.isFinite(Date.parse(date))&&new Date(date).toISOString().slice(0,10)===date;
 }
 function readProgress(text,day,library){
  const invalid=()=>{throw Error("Choose a valid Echo Valley guided visit file. Your current work is unchanged.")};
  let book;
  try{book=JSON.parse(text)}catch{invalid()}
  const checks=new Map(),shown=new Set();
  if(book?.format===withPractice){
   if(!Array.isArray(book.shown)||!book.shown.length||book.shown.length>practiceKeys.size)invalid();
   for(const word of book.shown){
    if(!practiceKeys.has(word)||shown.has(word))invalid();
    shown.add(word);
   }
  }
  if(book?.format===combined||shown.size){
   if(!library||Object.keys(book).length!==(shown.size?4:3)||!book.checks||typeof book.checks!=="object"||
      Array.isArray(book.checks))invalid();
   for(const [word,item] of Object.entries(book.checks)){
    if(!library.words.has(word)||!item||Object.keys(item).length!==2||typeof item.mark!=="string"||
       !Object.hasOwn(library.labels,item.mark)||!validDate(item.date,day))invalid();
    checks.set(word,{mark:item.mark,date:item.date});
   }
   if(!checks.size&&!shown.size)invalid();
  }else if(book?.format!==format||Object.keys(book).length!==2)invalid();
  if(!Array.isArray(book.rows)||(!book.rows.length&&!checks.size&&!shown.size)||book.rows.length>prompts.size)invalid();
  const seen=new Set();
  const rows=book.rows.map(item=>{
   if(!item||typeof item!=="object"||Object.keys(item).length!==4)invalid();
   const {word,mark,date,step}=item;
   if(!prompts.has(word)||seen.has(word)||typeof mark!=="string"||typeof date!=="string"||
      !Number.isInteger(step)||step<0||step>waits.length+1)invalid();
   if(mark==="new"){
    if(date!==""||step!==0)invalid();
   }else{
    if(!Object.hasOwn(labels,mark)||(mark==="alone")!==(step>0)||!validDate(date,day))invalid();
   }
   seen.add(word);
   return {word,mark,date,step};
  });
  return {rows,checks,shown};
 }
 // A game copy contains only the latest check for each word. It cannot
 // communicate deletions, determine same-day order or identify a learner.
 function mergeChecks(existing,incoming){
  if(incoming.rows.length||incoming.shown?.size||!incoming.checks.size)throw Error("Choose a checks-only export from the game. Use Open progress for a saved visit file.");
  const checks=new Map(existing),conflicts=[];
  let added=0,updated=0,older=0;
  for(const [word,item] of incoming.checks){
   const prior=existing.get(word);
   if(prior&&prior.date>item.date){older++;continue}
   if(prior&&prior.date===item.date){
    if(prior.mark!==item.mark)conflicts.push(word);
    continue;
   }
   if(prior)updated++;else added++;
   checks.delete(word);
   checks.set(word,item);
  }
  return {checks,added,updated,older,conflicts};
 }
 function focus(rows){
  // Use only observed difficulties. A skipped or unseen word does not nominate a pattern.
  const groups=new Map(),tracked=new Set(rows.map(r=>r.word)),blocked=new Set(tracked);
  for(const row of rows){
   const {word,mark}=row;
   if(partners.has(word))blocked.add(partners.get(word)[0]);
   if(mark==="new")continue;
   for(const clue of [prompts.get(word),alternatives[word]]){
    for(const token of clueWords(clue))blocked.add(token);
   }
   if(mark!=="miss"&&mark!=="help")continue;
   const pattern=patterns.get(word);
   if(!groups.has(pattern))groups.set(pattern,{pattern,miss:[],help:[]});
   groups.get(pattern)[mark].push(word);
  }
  const priorities=[...groups.values()].sort((a,b)=>b.miss.length-a.miss.length||b.help.length-a.help.length);
  for(const group of priorities.slice(0,3)){
   const {pattern,miss,help}=group;
   const sources=miss.concat(help);
   group.examples=[];
   for(const example of pattern.examples){
    const w=example.word;
    if(blocked.has(w)||clueWords(example.clue).some(token=>tracked.has(token))||
       sources.some(s=>pattern.root===s?w===s+"s":
      Math.min(s.length,w.length)>=3&&(s.includes(w)||w.includes(s))))continue;
    group.examples.push(example);
    blocked.add(w);
    if(partners.has(w))blocked.add(partners.get(w)[0]);
   }
  }
  return priorities.slice(0,3);
 }
 return {add,agenda,selection,record,encode,readProgress,mergeChecks,focus,nextDate,labels};
}

// Everything stays in this tab until a helper explicitly saves a file.
const visits=(()=>{
 const model=createVisitModel(prompts,alternatives,patterns,partners);
 const library=createCheckModel(checkLibrary);
 let checks=new Map();
 const shown=new Set();
 const hasProgress=()=>rows.length>0||checks.size>0||shown.size>0;
 const marks=new Map();
 let rows=[],previous=null,summary=[],retry="",day="",busy=false;
 function today(){
  const d=new Date();
  return [d.getFullYear(),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-");
 }
 function display(date){
  return new Date(date+"T00:00:00Z").toLocaleDateString("en-US",{month:"short",day:"numeric",year:"numeric",timeZone:"UTC"});
 }
 function message(text){el("visitMessage").textContent=text}
 function focusTitle(){el("visitInfo").focus()}
 function button(text,id,handler){
  const b=node("button",text);
  if(id)b.id=id;
  b.onclick=handler;
  return b;
 }
 function section(id,title){
  const box=el(id);
  box.hidden=!title;
  box.replaceChildren();
  if(title){
   const header=node("div","");
   header.className="row";
   header.append(node("h2",title));
   box.append(header);
  }
  return box;
 }
 function controls(){
  const editing=marks.size>0;
  el("recordVisit").disabled=el("clearVisit").disabled=!editing||busy;
  el("visitMarked").textContent=editing?marks.size+" marked · Finish or clear before saving.":"";
  el("saveVisits").disabled=!hasProgress()||editing||busy;
  el("printVisits").disabled=!rows.length||editing||busy;
  el("openPractice").disabled=el("openStarts").disabled=el("openLessons").disabled=el("openChecks").disabled=editing||busy;
  el("openChecks").textContent=checks.size?"Pattern checks · "+checks.size+" marked":"Pattern checks";
  el("loadVisits").disabled=el("addGameChecks").disabled=editing||busy;
  el("visitList").disabled=editing||!review.size||busy;
  el("visitRound").disabled=editing||busy||reviewing;
  el("visitStarter").disabled=editing||busy;
  el("visitAdd").disabled=editing||busy||!el("visitStarter").value;
  el("leaveVisits").disabled=busy;
  for(const b of document.querySelectorAll("#visitPractice button,#cancelRetry"))b.disabled=editing||busy;
 }
 function showWords(ready){
  const active=model.selection(ready,retry);
  el("visitToday").hidden=!active.length||!!previous;
  const list=el("visitWords");
  list.replaceChildren();
  if(el("visitToday").hidden)return;
  el("visitCount").textContent=active.length+" of "+ready.length+" ready";
  const pending=new Set(ready.map(r=>r.word));
  for(const row of active){
   const {word,step}=row,form=step%2?"B":"A";
   const clue=form==="A"?prompts.get(word):alternatives[word];
   const item=node("div",""),text=node("div","");
   item.className="visitCard visitItem";
   const status=step?"Due "+display(model.nextDate(row)):row.mark==="new"?"First try":"Retry";
   text.append(node("strong",word)," · "+skillKeys.get(patterns.get(word).s.id)+" · "+status);
   const line=node("p",form+" · "),[before,after]=clue.split("{word}");
   line.append(before,node("mark",word),after);
   text.append(line);
   if(clueWords(clue).some(w=>pending.has(w))){
    const note=node("span","Keep covered. This sentence includes another pending spelling.");
    note.className="overlap";text.append(note);
   }
   const choice=document.createElement("select");
   choice.required=true;
   choice.setAttribute("aria-label","Result for "+word);
   choice.append(new Option("Not tried",""));
   for(const [key,label] of Object.entries(model.labels))choice.append(new Option(label,key));
   choice.value=marks.get(word)||"";
   choice.onchange=()=>{
    if(choice.value)marks.set(word,choice.value);else marks.delete(word);
    controls();
   };
   item.append(text,choice);
   list.append(item);
  }
  if(retry)list.append(button("Back to all ready words","cancelRetry",()=>{
   retry="";renderVisits();
  }));
 }
 function showResult(ready){
  const box=section("visitResult",previous?"This visit":"");
  if(!previous)return;
  const detail=node("div","");
  detail.className="visitCard";
  for(const [mark,title] of Object.entries(model.labels)){
   const words=summary.filter(([,result])=>result===mark).map(([word])=>word);
   if(!words.length)continue;
   const p=node("p","");
   p.append(node("b",title+" · "+words.length),"  "+words.join(", "));
   detail.append(p);
  }
  const actions=node("div","");
  actions.className="actions";
  if(ready.length)actions.append(button("Next visit","nextVisit",()=>begin()));
  actions.append(button("Undo this visit","undoVisit",()=>{
   // Reopen the original day's selection even if other words became due overnight.
   rows=previous.rows;day=previous.day;previous=null;
   for(const [word,mark] of summary)marks.set(word,mark);
   summary=[];renderVisits();focusTitle();
  }));
  detail.append(actions);box.append(detail);
 }
 function showPractice(){
  const suggestions=model.focus(rows);
  const box=section("visitPractice",suggestions.length?"Practice after spelling":"");
  if(!suggestions.length)return;
  const intro=node("p","Choose one pattern. These suggestions use the latest misses, then words that needed help. Skips and untried words stay separate. Use the examples for practice only.");
  intro.className="visitCard";box.append(intro);
  for(const {pattern,help,miss,examples} of suggestions){
   const s=pattern.s;
   const card=node("article","");
   card.className="visitCard";
   card.append(node("h3",pattern.title),node("p",skillKeys.get(s.id)+" · "+s.title+" · "+s.lessons.join(", ")));
   for(const [name,targets] of [["Missed",miss],["Needed help",help]]){
    if(targets.length)card.append(node("p",name+" · "+targets.join(", ")));
   }
   card.append(node("p",s.tip));
   if(!examples.length){
    card.append(node("p","Use the writing idea below. This group has no other suitable examples left."));
   }else{
    const examplesBox=node("div",""),pager=node("div",""),range=node("span","");
    examplesBox.setAttribute("aria-live","polite");
    pager.className="actions";
    let offset=0;
    const more=button("More examples","",()=>{
     offset=offset+4<examples.length?offset+4:0;
     showExamples();
    });
    function showExamples(){
     examplesBox.replaceChildren();
     for(const {word,clue} of examples.slice(offset,offset+4)){
      const line=node("div","");
      line.className="visitExample";
      line.append(node("b",word+" · "),clue.replace("{word}",word));
      examplesBox.append(line);
     }
     const end=Math.min(offset+4,examples.length);
     more.textContent=end<examples.length?"More examples":"First examples";
     range.textContent=(offset+1)+"–"+end+" of "+examples.length;
    }
    showExamples();
    card.append(examplesBox);
    if(examples.length>4){
     pager.append(more,range);
     card.append(pager);
    }
   }
   card.append(node("p",pattern.write));
   const target=miss[0]||help[0];
   card.append(button("Retry "+target,"",()=>begin(target)));
   card.append(button("Check this pattern","",()=>panel.open(pattern)));
   box.append(card);
  }
 }
 function showAgenda({ready,waiting,done}){
  const agenda=el("visitAgenda");
  el("visitSchedule").hidden=!rows.length;
  agenda.replaceChildren();
  const dates=new Map();
  for(const r of waiting){
   const date=model.nextDate(r);
   if(!dates.has(date))dates.set(date,[]);
   dates.get(date).push(r.word+" ("+(r.step%2?"B":"A")+")");
  }
  function line(title,items){
   if(!items.length)return;
   const p=node("p","");
   p.append(node("b",title+" · "),items.join(", "));
   agenda.append(p);
  }
  line("Ready now",ready.map(r=>r.word));
  for(const [date,items] of dates)line(display(date),items);
  line("Finished the five follow-ups",done.map(r=>r.word));
  agenda.append(node("p","An independent spelling starts the next wait of 1, 3, 7, 14 or 30 days. Each date counts from the actual visit. A miss, hint or skip restarts that word. Keep placement separate."));
 }
 function renderVisits(){
  if(!marks.size)day=today();
  const state=model.agenda(rows,day),{ready,waiting,done}=state;
  const soon=waiting.length?" · Next check "+display(model.nextDate(waiting[0])):"";
  el("visitTitle").textContent="Guided visits · "+display(day);
  el("visitStats").textContent=rows.length?
   ready.length+" ready · "+waiting.length+" scheduled · "+done.length+" finished"+soon:
   checks.size?"Open Pattern checks for saved results or add words below.":"Choose words, try a pattern check or open a saved progress file.";
  el("visitList").textContent="Copy review list · "+review.size;
  el("visitRound").textContent="Copy current round · "+sheet.length;
  el("visitSetup").open=!rows.length;
  showWords(ready);showResult(ready);showPractice();showAgenda(state);controls();
 }
 function begin(target=""){
  retry=target;previous=null;summary=[];
  message("");renderVisits();focusTitle();
 }
 function append(words){
  const more=model.add(rows,words);
  const count=more.length-rows.length;
  if(count){rows=more;begin()}
  message(count?"Added "+count+" spellings. Existing progress was kept.":"These spellings are already in your visits.");
 }
 el("visitStarter").replaceChildren(new Option("Choose a starter",""),...levels.map((l,i)=>new Option(l.title+" · "+l.starter.title,String(i))));
 el("visitStarter").onchange=controls;
 el("visitAdd").onclick=()=>append(levels[Number(el("visitStarter").value)].starter.words);
 el("visitList").onclick=()=>append(review.keys());
 el("visitRound").onclick=()=>append(sheet.map(r=>r.word));
 el("clearVisit").onclick=()=>{marks.clear();renderVisits()};
 el("recordVisit").onclick=()=>{
  const updated=model.record(rows,marks,day,retry);
  previous={rows,day};summary=[...marks];rows=updated;
  marks.clear();
  message("Visit recorded in this tab. Save progress to keep it.");
  renderVisits();focusTitle();
 };
 el("printVisits").onclick=()=>window.print();
 function save(){
  download("Echo-Valley-visits.json",model.encode(rows,checks,shown),"application/json");
  message("Keep the latest progress file for your next visit.");
 }
 const shared={results:()=>checks,back:renderVisits,hasProgress,display,today,append,save};
 const panel=createCheckPanel(library,{
  ...shared,listed:()=>new Set(rows.map(r=>r.word)),lesson:key=>lessons.open(key)
 });
 const practice=createMorePractice(shown,()=>{
  controls();
  if(shown.size)message("Practice history is in this tab. Choose Save progress to keep it.");
 },()=>{
  const {ready,waiting}=model.agenda(rows,today());
  return new Set([...review.keys(),...ready.concat(waiting).map(row=>row.word)]);
 });
 const lessons=createLessonPanel(library,{...shared,rows:()=>rows,showCheck:panel.show,practice});
 const starts=createStartingGuide(library,{...shared,showCheck:panel.show});
 el("saveVisits").onclick=save;
 el("openPractice").onclick=()=>practice("",el("openPractice"));
 el("loadVisits").onclick=()=>el("visitFile").click();
 el("addGameChecks").onclick=()=>el("gameChecksFile").click();
 el("visitFile").onchange=event=>readFile(event,false);
 el("gameChecksFile").onchange=event=>readFile(event,true);
 async function readFile(event,merge){
  const file=event.target.files[0];
  if(!file||busy||marks.size)return;
  event.target.value="";
  busy=true;
  el("visits").inert=true;
  try{
   if(file.size>1024*1024)throw Error("Choose an Echo Valley progress file under 1 MB.");
   const incoming=model.readProgress(await file.text(),today(),library);
   if(merge){
    const change=model.mergeChecks(checks,incoming);
    const {added,updated,older,conflicts}=change;
    const kept=(older?" Kept "+older+" newer caller results.":"")+
     (conflicts.length?" Kept caller marks for same-day differences · "+conflicts.join(", ")+".":"");
    if(!added&&!updated){message("No new or later results."+kept);return}
    const prompt="Check that this is the same learner. Add "+added+" results and replace "+updated+
     " with later marks? All guided visits and review dates stay in place. Keep "+older+
     " newer caller marks and "+conflicts.length+" same-day differences.";
    if(!confirm(prompt)){message("Import canceled. No results changed.");return}
    checks=change.checks;panel.reset();lessons.reset();
    renderVisits();focusTitle();
    message("Added "+added+" and updated "+updated+" check results."+kept+" Save progress to keep this plan.");
    return;
   }
   if(hasProgress()&&!confirm("Replace this learner’s guided visits, pattern checks and practice history with the saved progress?"))return;
   shown.clear();
   for(const word of incoming.shown)shown.add(word);
   rows=incoming.rows;checks=incoming.checks;panel.reset();lessons.reset();starts.reset();
   begin();
   message("Opened progress for "+rows.length+" visit words, "+checks.size+" pattern checks and "+shown.size+" practice words.");
  }catch(error){
   message(error.message||"Could not open that file.");
  }finally{
   busy=false;el("visits").inert=false;controls();
  }
 }
 el("openVisits").onclick=()=>{
  el("round").hidden=el("openSentences").hidden=el("openVisits").hidden=true;
  el("visits").hidden=false;
  renderVisits();focusTitle();
 };
 window.addEventListener("focus",()=>{
  if(!el("visits").hidden&&!busy&&!marks.size&&day!==today())renderVisits();
 });
 el("leaveVisits").onclick=()=>{
  el("visits").hidden=true;
  el("round").hidden=el("openSentences").hidden=el("openVisits").hidden=false;
  el("openVisits").focus();
 };
 return {reset(){
  if(hasProgress()&&!confirm("Clear this learner’s guided visits, pattern checks and practice history too? Save progress first if you want to keep them."))return false;
  shown.clear();checks.clear();panel.reset();lessons.reset();starts.reset();
  rows=[];marks.clear();retry="";previous=null;summary=[];
  el("visitStarter").value="";message("");renderVisits();return true;
 }};
})();
