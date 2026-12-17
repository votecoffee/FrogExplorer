// Use only the three helper marks on the selected form. Nothing here
// assigns a reading level, writes a score or consumes a practice visit.
function startingAction(counts){
 if(counts.miss){
  if(counts.focus)return "mixed";
  if(counts.miss>=2)return "repeat";
  return counts.independent+counts.help+counts.skip<3?"again":"mixed";
 }
 if(counts.part)return "part";
 if(counts.help)return "help";
 if(counts.whole)return "whole";
 return counts.skip?"skip":"open";
}

function createStartingGuide(library,actions){
 const panel=el("startPanel"),pick=el("startPick"),form=el("startForm"),list=el("startRows");
 const choices=[
  {title:"Story and sound play",band:"Preschool",coach:"Choose one invitation. Follow the child’s lead. Accept gestures or a familiar language. No spelling, typing or score is needed."},
  ...startingGuide.settings,
  ...startingGuide.levels.map((route,i)=>({...levels[i],...route}))
 ];
 const indices=new Map(library.cards.map((card,i)=>[card.key,i]));
 pick.replaceChildren(new Option("Choose a setting or skill level",""),
  ...choices.map((route,i)=>new Option(i<=startingGuide.settings.length?
   route.band+" · "+route.title:"Level "+(i-startingGuide.settings.length)+" · "+route.title,String(i))));
 function reset(){
  pick.value="";form.value="a";list.replaceChildren();
  el("startCoach").textContent=el("startSummary").textContent="";
  el("startPrint").disabled=true;el("startDirections").hidden=el("startSwitch").hidden=true;
 }
 function render(){
  const selected=pick.value!==""?choices[Number(pick.value)]:null;
  list.replaceChildren();
  el("startDirections").hidden=el("startSwitch").hidden=!selected?.patterns;
  el("startPrint").disabled=!selected;
  el("startSave").disabled=!actions.hasProgress();
  el("startStatus").textContent=actions.hasProgress()?"Save progress before closing this tab.":"";
  el("startSummary").textContent=selected?selected.band+" · "+selected.title:"";
  el("startCoach").textContent=selected?.coach||"Choose a familiar setting or skill. Age is a guide. To use a saved record, choose Back to visits, then Open progress.";
  if(!selected)return;
  if(!selected.patterns){
   for(const activity of startingGuide.play){
    const box=node("article","");box.className="visitCard";
    box.append(node("h3",activity.title),node("p",activity.invite),node("b","Another day"),node("p",activity.later));
    list.append(box);
   }
   return;
  }
  const key=form.value,results=actions.results();
  let tried=0;
  for(const code of selected.patterns){
   const index=indices.get(code),card=library.cards[index];
   const counts=library.report(card[key],results);
   const total=counts.independent+counts.help+counts.skip;
   if(total)tried++;
   const state=startingAction(counts),advice=startingGuide.actions[state];
   const box=node("article",""),body=node("div",""),go=node("button","Open "+code+" · "+key.toUpperCase());
   box.className="visitCard startPattern";
   const score=counts.independent?"Focus "+counts.focus+"/"+counts.independent+" · Whole word "+counts.whole+"/"+counts.independent:"No independent attempts";
   body.append(node("h3",code+" · "+card.pattern));
   if(total)body.append(node("p",score+" · Help "+counts.help+" · Skip "+counts.skip+" · Untried "+(3-total)));
   body.append(node("b",advice.title));
   if(total)body.append(node("p",advice.note));
   go.setAttribute("aria-label","Open "+code+" · "+card.pattern+" · Check "+key.toUpperCase());
   go.onclick=()=>{
    panel.hidden=true;
    actions.showCheck(index,key,()=>open(code));
   };
   go.id="startGo"+code;
   box.append(body,go);list.append(box);
  }
  el("startSummary").textContent+=" · Check "+key.toUpperCase()+" · "+tried+" of "+selected.patterns.length+" patterns visited";
 }
 function open(returnTo=""){
  el("visits").hidden=true;panel.hidden=false;
  render();
  (returnTo?el("startGo"+returnTo):el("startTitle")).focus();
 }
 pick.onchange=()=>{form.value="a";render()};
 form.onchange=render;
 el("openStarts").onclick=()=>open();
 el("startBack").onclick=()=>{
  panel.hidden=true;el("visits").hidden=false;actions.back();el("openStarts").focus();
 };
 el("startPrint").onclick=()=>window.print();
 el("startSave").onclick=()=>{
  actions.save();el("startStatus").textContent="Keep the latest progress file. Open it under Guided visits next time.";
 };
 return {reset};
}
