// The spelling key is for the helper. A focus decision depends on where the
// letters occur and what was said, so never infer it from a substring match.
function createCheckModel(library){
 const labels={whole:"Whole word",part:"Focus only",miss:"Revisit focus",help:"Needed help",skip:"Skipped"};
 const words=new Set();
 const cards=library.map((entry,i)=>{
  const card={...entry,key:"P"+String(i+1).padStart(3,"0")};
  for(const form of ["a","b"]){
   card[form]=entry[form].map(marked=>{
    const word=marked.replace(/[\[\]]/g,"");
    words.add(word);
    return {marked,word};
   });
  }
  return card;
 });
 function report(items,results){
  const counts={whole:0,part:0,miss:0,help:0,skip:0},practice=[];
  for(const {word} of items){
   const result=results.get(word);
   if(!result)continue;
   counts[result.mark]++;
   if(["part","miss","help"].includes(result.mark))practice.push(word);
  }
  const independent=counts.whole+counts.part+counts.miss;
  const focus=counts.whole+counts.part;
  return {...counts,independent,focus,practice};
 }
 function advice({whole,part,miss,help,skip}){
  if(miss)return "Model the highlighted part. Cover it, then ask for another try without a letter clue.";
  if(part)return "The focus was correct. Compare the other letters with the model and practice the part that changed.";
  if(help)return "Try again with less help. Keep supported writing separate from independent spelling.";
  if(whole)return "Ask for a new sentence using one word. Try a different example on a later visit.";
  if(skip)return "Return when the learner is ready. A skip tells us nothing about the spelling.";
  return "Mark only today’s attempts. Recording replaces the latest result for each marked word.";
 }
 return {cards,words,labels,report,advice};
}

function markedSpelling(marked){
 const key=node("strong","");
 for(const [i,part] of marked.split(/[\[\]]/).entries()){
  if(part)key.append(i%2?node("mark",part):part);
 }
 return key;
}

function createCheckPanel(model,actions){
 const {cards,labels}=model;
 const level=el("checkLevel"),pattern=el("checkPattern"),form=el("checkForm");
 const jump=el("checkJump"),message=el("checkMessage");
 const drafts=new Map();
 const skills=new Map(groups.map(s=>[s.id,s]));
 const skillOf=card=>skills.get(card.skill);
 const levelOf=card=>levels.findIndex(l=>l.skills.includes(skillOf(card)));
 const current=()=>cards[Number(pattern.value)];
 const caption=card=>card.key+" · "+card.pattern;

 function controls(){
  const editing=drafts.size>0;
  el("teachPattern").disabled=editing;
  for(const item of [level,pattern,form,jump,el("closeChecks"),el("printCheck"),el("addCheckWords")]){
   item.disabled=editing||Boolean(returnToGuide&&[level,pattern,form,jump].includes(item));
  }
  el("recordCheck").disabled=el("clearCheck").disabled=!editing;
  el("saveChecks").disabled=editing||!actions.hasProgress();
  if(editing)message.textContent="Record or clear the marks to continue.";
 }
 function addWord({word,marked},saved,listed){
  const row=node("div",""),copy=node("div",""),key=markedSpelling(marked);
  row.className="visitCard visitItem";
  const sentence=form.value==="a"?prompts.get(word):alternatives[word];
  copy.append(key,node("p",sentence.replace("{word}",word)));
  if(listed.has(word)||recent.has(word)||review.has(word)){
   const warning=node("span",listed.has(word)?"Already in guided visits":"Also in this caller’s practice");
   warning.className="overlap";copy.append(warning);
  }
  if(saved){
   const last=node("p","Last · "+actions.display(saved.date)+" · "+labels[saved.mark]);
   last.className="saved";copy.append(last);
  }
  const choice=document.createElement("select");
  choice.required=true;
  choice.setAttribute("aria-label","Check result for "+word);
  choice.append(new Option(saved?"Keep last result":"Not tried",""));
  for(const [value,label] of Object.entries(labels))choice.append(new Option(label,value));
  if(saved)choice.append(new Option("Remove result","remove"));
  choice.onchange=()=>{
   if(choice.value)drafts.set(word,choice.value);else drafts.delete(word);
   message.textContent="";
   controls();
  };
  row.append(copy,choice);
  el("checkWords").append(row);
 }
 function history(card,results,listed){
  const box=el("checkHistory");
  box.replaceChildren();
  for(const key of ["a","b"]){
   const items=card[key];
   const r=model.report(items,results);
   const tried=r.independent+r.help+r.skip;
   const line=node("p","");
   line.append(node("b",key.toUpperCase()+" · "));
   if(!tried)line.append("No results yet");
   else{
    const score=r.independent?"Focus "+r.focus+"/"+r.independent+" · Whole word "+r.whole+"/"+r.independent:"No independent attempts";
    line.append(score+" · Help "+r.help+" · Skipped "+r.skip+" · Untried "+(items.length-tried));
   }
   box.append(line);
  }
  const chosen=model.report(card[form.value],results);
  const advice=startingGuide.actions[startingAction(chosen)];
  el("checkNext").textContent=returnToGuide?advice.title+" · "+advice.note:model.advice(chosen);
  const add=el("addCheckWords");
  const fresh=chosen.practice.filter(w=>!listed.has(w));
  add.hidden=!fresh.length;
  add.textContent="Copy to visits · "+fresh.join(", ");
  add.onclick=()=>{close();actions.append(fresh)};
  const recorded=[];
  for(const [i,item] of cards.entries()){
   for(const key of ["a","b"]){
    if(item[key].some(({word})=>results.has(word))){
     recorded.push(new Option(caption(item)+" · "+key.toUpperCase(),i+key));
    }
   }
  }
  jump.hidden=!recorded.length;
  jump.replaceChildren(new Option("Recorded checks · "+recorded.length,""),...recorded);
 }
 function render(){
  const card=current(),skill=skillOf(card);
  const listed=actions.listed(),results=actions.results();
  message.textContent="";
  el("checkName").textContent=caption(card)+" · Check "+form.value.toUpperCase();
  el("checkSkill").textContent=skillKeys.get(skill.id)+" · "+skill.title+" · "+skill.lessons.join(", ");
  el("checkFocus").textContent=card.focus;
  el("checkWriting").textContent=patterns.get(card.a[0].word).write;
  el("checkWords").replaceChildren();
  for(const item of card[form.value])addWord(item,results.get(item.word),listed);
  history(card,results,listed);controls();
 }
 function choose(index,key){
  level.value=String(levelOf(cards[index]));
  pattern.replaceChildren();
  cards.forEach((card,i)=>{
   if(levelOf(card)===Number(level.value))pattern.append(new Option(caption(card),String(i)));
  });
  pattern.value=String(index);
  form.value=key;
  render();
 }
 function open(group){
  let index=Number(pattern.value||0),key=form.value||"a";
  if(group){
   index=cards.findIndex(c=>c.skill===group.s.id&&c.pattern===group.title);
   key="a";
  }else if(!pattern.value&&actions.results().size){
   // A freshly restored file opens the last recorded form, including check-only files.
   const last=[...actions.results().keys()].at(-1);
   index=cards.findIndex(c=>c.a.concat(c.b).some(item=>item.word===last));
   key=cards[index].a.some(item=>item.word===last)?"a":"b";
  }
  show(index,key);
 }
 let returnToGuide=null;
 function show(index,key,back=null){
  returnToGuide=back;
  el("closeChecks").textContent=back?"Back to starting guide":"Back to visits";
  el("visits").hidden=true;
  el("checkPanel").hidden=false;
  choose(index,key);
  el("checkTitle").focus();
 }
 function close(returnToStart=false){
  el("checkPanel").hidden=true;
  const back=returnToGuide;
  returnToGuide=null;
  if(returnToStart&&back){back();return}
  el("visits").hidden=false;
  actions.back();
  el("openChecks").focus();
 }
 function reset(){
  returnToGuide=null;
  drafts.clear();
  pattern.replaceChildren();form.value="a";
  el("checkWords").replaceChildren();el("checkHistory").replaceChildren();
  el("checkNext").textContent="";jump.replaceChildren();
  el("addCheckWords").textContent="";el("addCheckWords").onclick=null;
 }
 level.replaceChildren(...levels.map((l,i)=>new Option(l.title+" · "+l.band,String(i))));
 level.onchange=()=>choose(cards.findIndex(card=>levelOf(card)===Number(level.value)),"a");
 pattern.onchange=()=>{form.value="a";render()};
 form.onchange=render;
 jump.onchange=()=>{
  if(jump.value)choose(Number(jump.value.slice(0,-1)),jump.value.slice(-1));
 };
 el("openChecks").onclick=()=>open();
 el("teachPattern").onclick=()=>actions.lesson(current().key);
 el("closeChecks").onclick=()=>close(true);
 el("printCheck").onclick=()=>window.print();
 el("clearCheck").onclick=()=>{drafts.clear();render()};
 el("recordCheck").onclick=()=>{
  const date=actions.today();
  const results=actions.results();
  for(const [word,mark] of drafts){
   results.delete(word);
   if(mark!=="remove")results.set(word,{mark,date});
  }
  drafts.clear();render();
  message.textContent=actions.hasProgress()?"Recorded in this tab. Save progress before closing.":"All results cleared from this tab.";
  el("checkTitle").focus();
 };
 el("saveChecks").onclick=()=>{actions.save();message.textContent="Open the latest file under Guided visits next time."};
 return {open,show,reset};
}
