// The helper's checks, the lesson examples and these sets use distinct words.
// Only the selected spelling is ever mounted in the learner's feedback area.
function createMorePractice(shown,onReturn,getHeld){
 const panel=el("morePanel"),level=el("moreLevel"),pattern=el("morePattern");
 const title=el("moreStep"),tip=el("moreTip"),input=el("moreInput"),answer=el("moreAnswer");
 const first=el("moreFirst"),second=el("moreSecond"),hint=el("moreHint");
 const paper=el("morePaper");
 const resume=el("moreContinue");
 const form=el("moreForm"),retry=el("moreRetry"),next=el("moreNext");
 let held,words=[],set=0,position=0,studied=false,origin,trigger;
 const counts=n=>n+(n===1?" word":" words");
 function start(batch,number){
  words=batch;set=number;position=0;preparePaper();promptWord(false);
 }
 const cover=text=>text.replace(/[a-z]+(?:['‘’][a-z]*)?/gi,part=>
  held.has(part.toLowerCase().replace(/[‘’]/g,"'"))?"…":part);
 function clear(){
  input.value=answer.textContent=first.textContent=second.textContent=hint.textContent="";
  answer.hidden=true;
 }
 function screen(mode){
  clear();
  el("morePick").hidden=el("moreMenu").hidden=mode!=="menu";
  el("morePrint").hidden=el("moreChoose").hidden=el("morePlay").hidden=mode!=="play";
  if(mode!=="play")paper.replaceChildren();
  el("moreBack").hidden=mode==="cover";
  el("moreBack").textContent=mode==="play"?"Finish practice":
   origin===el("lessonPanel")?"Back to teaching plan":"Back to visits";
  el("moreCover").hidden=mode!=="cover";
 }
 function menu(){
  screen("menu");
  title.textContent="More practice";
  tip.textContent="Find one word for both blanks. Showing an answer marks it as seen here. Pass leaves it for later.";
  const sets=practiceLibrary[pattern.value],list=el("moreSets");
  let blocked=0,left=0;
  resume.hidden=true;resume.onclick=null;
  list.replaceChildren();
  sets.forEach((batch,i)=>{
   const available=batch.filter(word=>!held.has(word));
   const fresh=available.filter(word=>!shown.has(word));
   left+=fresh.length;
   if(fresh.length&&resume.hidden){
    resume.hidden=false;
    resume.textContent="Continue · Set "+(i+1)+" · "+counts(fresh.length);
    resume.onclick=()=>start(fresh,i+1);
   }
   blocked+=batch.length-available.length;
   const button=node("button",""),total=available.length;
   button.disabled=!total;
   button.append(node("span","Set "+(i+1)),node("small",total?counts(total):"Held"));
   button.onclick=()=>start(available,i+1);
   list.append(button);
  });
  el("moreLeft").textContent=(left?counts(left)+" left in this pattern. Choose a numbered set to include repeats.":
   "No unseen words available. Repeat a set or try a sentence of your own.")+
   (blocked?" Words on the review list or in unfinished visits stay covered.":"");
  el("moreNote").textContent="These words differ from the lesson and both checks. Keep your place with Save progress on the helper screen.";
 }
 function choose(key){
  const lessons=lessonLibrary.filter(item=>item.level===level.value);
  pattern.replaceChildren(...lessons.map(item=>new Option(item.key+" · "+cover(item.pattern),item.key)));
  pattern.value=key||lessons[0].key;
  menu();
 }
 function clues(word){
  const count=word.replace(/'/g,"").length;
  return {
   first:cover(prompts.get(word).replace("{word}","____")),
   second:cover(alternatives[word].replace("{word}","____")),
   hint:"Starts with "+word[0]+" · "+count+" letters"+(word.includes("'")?" and an apostrophe":"")
  };
 }
 function preparePaper(){
  // Build from blank sentences only, even if the learner is viewing feedback.
  paper.replaceChildren(node("h2",pattern.value+" · Set "+set),
   node("p","Find the word that fits both blanks. Write it on the line."));
  words.forEach((word,i)=>{
   const item=clues(word),row=node("article","");
   row.append(node("h3",(i+1)+" · "+item.hint),node("p",item.first),node("p",item.second));
   paper.append(row);
  });
 }
 el("morePrint").onclick=()=>window.print();
 function promptWord(afterStudy){
  screen("play");
  studied=afterStudy;
  const item=clues(words[position]);
  title.textContent=studied?"Spell again":"Which word fits both blanks?";
  tip.textContent=pattern.value+" · Set "+set+" · Word "+(position+1)+" / "+words.length;
  first.textContent=item.first;
  second.textContent=item.second;
  hint.textContent=item.hint;
  retry.hidden=true;next.textContent="Pass";
  form.hidden=el("moreStudy").hidden=false;
  el("moreSubmit").disabled=true;
  input.focus();
 }
 function compare(value){
  const word=words[position],match=value===word;
  // Keep only the revealed target. Its position in the set can change between editions.
  shown.delete(word);shown.add(word);
  clear();
  title.textContent=value?(match?"Spelling matches":"Compare the spelling"):"Study the word";
  tip.textContent=value?(studied?"After study":"First try"):"Read the word, then cover it and try again.";
  answer.textContent=word;answer.hidden=false;
  if(value&&!match)first.textContent="You wrote "+cover(value);
  second.textContent=cover(alternatives[word].replace("{word}",word));
  form.hidden=el("moreStudy").hidden=true;
  retry.hidden=false;
  next.textContent=position+1<words.length?"Next word":"Finish set";
  title.focus();
 }
 input.oninput=()=>{el("moreSubmit").disabled=!input.value.trim()};
 form.onsubmit=event=>{
  event.preventDefault();
  const value=input.value.trim().toLowerCase().replace(/[‘’]/g,"'");
  if(value)compare(value);
 };
 el("moreStudy").onclick=()=>compare("");
 retry.onclick=()=>promptWord(true);
 next.onclick=()=>{
  if(++position<words.length)promptWord(false);
  else{menu();tip.textContent="End of set "+set+". Try a sentence of your own or choose another set.";title.focus()}
 };
 level.replaceChildren(...levels.map(item=>new Option(item.title,item.id)));
 level.onchange=()=>choose("");
 pattern.onchange=menu;
 el("moreChoose").onclick=()=>{menu();title.focus()};
 el("moreBack").onclick=()=>{
  screen("cover");
  title.textContent="Hand back to the helper";tip.textContent="";
  title.focus();
 };
 el("moreReturn").onclick=()=>{
  panel.hidden=true;origin.hidden=false;
  words=[];held=null;
  resume.onclick=null;
  el("moreSets").replaceChildren();pattern.replaceChildren();
  onReturn();
  trigger.focus();trigger=origin=null;
 };
 return (key,button)=>{
  held=getHeld();trigger=button;
  origin=el(key?"lessonPanel":"visits");
  origin.hidden=true;panel.hidden=false;
  const last=key||practiceKeys.get([...shown].at(-1));
  level.value=last?lessonLibrary.find(item=>item.key===last).level:levels[0].id;
  choose(last);title.focus();
 };
}
