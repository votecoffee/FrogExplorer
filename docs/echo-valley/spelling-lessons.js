// Rebuild from current evidence. The plan never writes scores or moves review dates.
function teachingPlan(library,lessons,results,rows){
 const visits=new Map(rows.map(row=>[row.word,row]));
 const priorities=["miss","part","help","inspect","apply"];
 const all=lessons.map((lesson,index)=>{
  const card=library.cards[index],pattern=patterns.get(card.a[0].word);
  const evidence={miss:[],part:[],help:[],inspect:[],apply:[],later:[],skip:[]};
  const forms={};
  for(const key of ["a","b"]){
   forms[key]=library.report(card[key],results);
   for(const {word} of card[key]){
    const check=results.get(word);
    if(!check)continue;
    const visit=visits.get(word);
    // Records have day precision. Never assume the order of two same-day attempts.
    if(check.mark==="skip")evidence.skip.push(word);
    else if(check.mark==="whole")evidence.apply.push(word);
    else if(visit?.mark==="alone"&&visit.date>check.date)evidence.later.push(word);
    else evidence[check.mark].push(word);
   }
  }
  // A whole-word miss alone does not tell us which part went wrong.
  for(const word of pattern.words){
   const visit=visits.get(word);
   if(visit?.mark!=="miss"&&visit?.mark!=="help")continue;
   const check=results.get(word);
   if(check&&check.mark!=="skip"&&(check.date>visit.date||["miss","part","help"].includes(check.mark)))continue;
   evidence.inspect.push(word);
  }
  const reason=priorities.find(k=>evidence[k].length)||(evidence.later.length?"apply":"");
  return {lesson,index,pattern,forms,evidence,reason};
 });
 const plan=all.filter(item=>item.reason).sort((a,b)=>{
  const rank=priorities.indexOf(a.reason)-priorities.indexOf(b.reason);
  if(rank)return rank;
  for(const key of priorities.slice(0,-1)){
   const difference=b.evidence[key].length-a.evidence[key].length;
   if(difference)return difference;
  }
  return a.index-b.index;
 });
 return {all,plan};
}

// The learner display receives only the two modeled spellings. The independent
// word, dictation sentences and saved evidence stay in the helper view.
function createLessonDisplay(){
 const screen=el("lessonDisplay"),face=el("displayWord"),title=el("displayTitle");
 let words=[],index=0,marked=false,trigger=null;
 function draw(){
  const covered=index===2;
  title.textContent=covered?"Hand back to the helper":index===0?"Read together":"Your turn";
  el("displayPosition").textContent=covered?"":(index+1)+" of 2";
  for(const id of ["displayFirst","displayFocus","displayNext","displayCover"])el(id).hidden=covered;
  el("displayReturn").hidden=!covered;
  face.replaceChildren();
  if(!covered){
   const spelling=words[index],plain=spelling.replace(/[\[\]]/g,"");
   face.style.setProperty("--word-size",Math.min(24,103/plain.length)+"cqi");
   face.append(marked?markedSpelling(spelling):node("strong",plain));
   el("displayFirst").disabled=index===0;
   el("displayFocus").textContent=marked?"Hide focus":"Show focus";
   el("displayNext").textContent=index===0?"Next word":"Finish";
  }
 }
 function change(to){
  index=to;marked=false;draw();title.focus();
 }
 el("displayFirst").onclick=()=>change(0);
 el("displayNext").onclick=()=>change(index+1);
 el("displayCover").onclick=()=>change(2);
 el("displayFocus").onclick=()=>{marked=!marked;draw()};
 el("displayReturn").onclick=()=>{
  words=[];screen.hidden=true;el("lessonPanel").hidden=false;
  trigger.focus();trigger=null;
 };
 return (examples,button)=>{
  trigger=button;words=examples;el("lessonPanel").hidden=true;screen.hidden=false;
  change(0);
 };
}

function createLessonPanel(library,actions){
 const display=createLessonDisplay();
 const filter=el("lessonFilter"),level=el("lessonLevel"),pick=el("lessonPick");
 const box=el("lessonList"),message=el("lessonMessage");
 const levelsById=new Map(levels.map(row=>[row.id,row.title]));
 const labels={
  miss:"Teach the focus",part:"Check other letters",help:"Try with less help",
  inspect:"Find the difficult part",apply:"Apply in writing"
 };
 const next={
  miss:"Show the marked letters. Work through the second word together, then cover both examples before the last try.",
  part:"The learner got the focus right. Compare the rest of the attempted word with its spelling. Practice the first place they differ. Use the examples only if useful.",
  help:"Model one word. Let the learner lead the second. On the last word, wait before offering a letter.",
  inspect:"A guided word needed work. Ask the learner to spell it again. Check which part caused difficulty before teaching this pattern.",
  apply:"Try the last word first, with the examples covered. Ask for a new sentence. Return to the model if needed."
 };
 let view=null,filtered=[],offset=0;
 function button(title,handler){
  const b=node("button",title);
  b.onclick=handler;
  return b;
 }
 function reset(){
  view=null;filtered=[];offset=0;
  box.replaceChildren();pick.replaceChildren();
  message.textContent=el("lessonStats").textContent=el("lessonRange").textContent="";
 }
 function leave(){
  reset();el("lessonPanel").hidden=true;el("visits").hidden=false;
  actions.back();el("openLessons").focus();
 }
 function showEvidence(parent,{reason,evidence,forms}){
  const detail=node("div","");
  detail.className="lessonEvidence";
  const line=(title,values)=>{
   if(!values.length)return;
   const p=node("p","");
   p.append(node("b",title+" · "),values.join(", "));
   detail.append(p);
  };
  line("Revisit focus",evidence.miss);
  line("Focus only",evidence.part);
  line("Needed help",evidence.help);
  line("From guided visits",evidence.inspect);
  line("Later spelled alone in visits",evidence.later);
  for(const key of ["a","b"]){
   const r=forms[key];
   if(!r.independent&&!r.help&&!r.skip)continue;
   const counts=r.independent?"Focus "+r.focus+"/"+r.independent+" · Whole word "+r.whole+"/"+r.independent:"No independent attempts";
   detail.append(node("p","Check "+key.toUpperCase()+" · "+counts+" · Help "+r.help+" · Skipped "+r.skip));
  }
  if(reason)detail.append(node("p",next[reason]));
  else if(evidence.skip.length)detail.append(node("p","Only skips so far. Try again when the learner is ready."));
  else return;
  parent.append(detail);
 }
 function lessonCard(item,listed){
  const {lesson,index,pattern,reason}=item;
  const card=node("article",""),header=node("div",""),body=node("div","");
  card.className="sheet";header.className="row";body.className="lessonBody";
  const tag=node("span",labels[reason]||"Browse");
  tag.className="lessonReason";
  header.append(node("h3",lesson.key+" · "+lesson.pattern),tag);
  const source=node("p",levelsById.get(lesson.level)+" · "+skillKeys.get(lesson.skill)+" · "+pattern.s.title);
  source.className="skillKey";
  body.append(source);
  showEvidence(body,item);
  const model=node("p","");
  model.append(node("b","Teaching move · "),lesson.teach);
  body.append(model);
  const fresh=[];
  lesson.examples.forEach((marked,i)=>{
   const word=marked.replace(/[\[\]]/g,"");
   const line=node("div",""),wordBox=node("div","");
   line.className="lessonExample";
   wordBox.append(markedSpelling(marked));
   if(!listed.has(word))fresh.push(word);
   if(listed.has(word))wordBox.append(node("small","In guided visits"));
   else if(recent.has(word)||review.has(word))wordBox.append(node("small","In caller practice"));
   line.append(node("b",["Show","Together","Try alone"][i]),wordBox,node("span",prompts.get(word).replace("{word}",word)));
   body.append(line);
  });
  const follow=node("p","");
  follow.append(node("b","After spelling · "),"Use one word in a new sentence. A helper can write it down.");
  body.append(node("p","Meaning clue for the last word · "+lesson.clue),
   follow,node("p","Course connection · "+lesson.lesson+" · "+lesson.title));
  const buttons=node("div","");
  buttons.className="actions";
  const show=button("Show word cards",()=>display(lesson.examples.slice(0,2),show));
  show.className="primary";
  buttons.append(show);
  const more=button("More practice · "+lesson.key,()=>actions.practice(lesson.key,more));
  buttons.append(more);
  if(fresh.length){
   const add=button("Copy "+fresh.length+(fresh.length===1?" word":" words")+" to visits",()=>{
    leave();actions.append(fresh);
   });
   buttons.append(add);
  }
  for(const key of ["a","b"])buttons.append(button("Check "+key.toUpperCase(),()=>{
   reset();el("lessonPanel").hidden=true;
   actions.showCheck(index,key);
  }));
  body.append(buttons);
  card.append(header,body);
  return card;
 }
 function render(){
  const single=!!pick.value;
  const visible=single?filtered.filter(r=>r.lesson.key===pick.value):filtered.slice(offset,offset+3);
  const start=single?filtered.indexOf(visible[0]):offset;
  el("lessonPrev").disabled=start<=0;
  el("lessonNext").disabled=start+visible.length>=filtered.length;
  el("lessonPrint").disabled=!visible.length;
  el("lessonRange").textContent=!visible.length?"No matching lessons":
   (start+1)+(visible.length>1?"–"+(start+visible.length):"")+" of "+filtered.length;
  const listed=new Set(actions.rows().map(row=>row.word));
  box.replaceChildren(...visible.map(item=>lessonCard(item,listed)));
  if(!visible.length)box.append(node("p","Try another level or choose All lessons. Only recorded attempts can suggest a lesson."));
 }
 function refresh(selected=""){
  offset=0;
  const mode=filter.value;
  filtered=(mode==="all"?view.all:view.plan).filter(({lesson,reason})=>
   (!level.value||lesson.level===level.value)&&(mode==="all"||mode==="plan"||mode===reason));
  pick.replaceChildren(new Option("Three at a time",""),...filtered.map(({lesson})=>
   new Option(lesson.key+" · "+lesson.pattern,lesson.key)));
  pick.value=selected;
  render();
 }
 function step(direction){
  if(pick.value){
   const index=filtered.findIndex(r=>r.lesson.key===pick.value);
   pick.value=filtered[index+direction].lesson.key;
  }else offset+=direction*3;
  render();el("lessonHeader").focus();
 }
 function open(selected=""){
  view=teachingPlan(library,lessonLibrary,actions.results(),actions.rows());
  el("visits").hidden=el("checkPanel").hidden=true;
  el("lessonPanel").hidden=false;
  el("lessonSave").disabled=!actions.hasProgress();
  const count=view.plan.length;
  el("lessonStats").textContent=count?
   count+(count===1?" pattern":" patterns")+" with results. Start with missed focus letters, then check other errors and supported words. Skips alone never suggest a lesson.":
   "Browse the lessons or record a pattern check to build a plan. Skips and untried words stay out of recommendations.";
  filter.value=selected||!count?"all":"plan";
  level.value="";
  message.textContent="";
  refresh(selected);
  el("lessonHeader").focus();
 }
 level.replaceChildren(new Option("All levels",""),...levels.map(l=>new Option(l.title,l.id)));
 filter.onchange=level.onchange=()=>refresh();
 pick.onchange=render;
 el("lessonPrev").onclick=()=>step(-1);
 el("lessonNext").onclick=()=>step(1);
 el("lessonPrint").onclick=()=>window.print();
 el("lessonSave").onclick=()=>{actions.save();message.textContent="Open the latest file in Guided visits to rebuild this plan."};
 el("openLessons").onclick=()=>open();
 el("leaveLessons").onclick=leave;
 return {open,reset};
}
