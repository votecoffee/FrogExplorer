// Run the exact exported model. No browser, network or third-party packages.
const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const pages=process.argv.slice(2).map(file=>fs.readFileSync(file,"utf8"));
assert.equal(pages.length,3);
const books=pages.map(html=>JSON.parse(html.split('<script id="library" type="application/json">')[1].split("</script>")[0]));
assert.deepEqual(books.map(b=>b.role),[0,1,2]);
assert.equal(new Set(books.map(b=>b.edition)).size,1);
const [editor,one,two]=pages.map((html,i)=>{
 const source=html.split("<script>")[1].split("</script>")[0];
 new vm.Script(source);
 return vm.runInNewContext(source.slice(0,source.lastIndexOf("\nlaunch("))+"\nclueReview(book)",{book:books[i]});
});
const sample=pattern=>books[0].cards.find(c=>c.pattern===pattern);
function complete(card){
 const a=one.start(card.code),b=two.start(card.code);
 for(const {id,target} of card.items){
  a.rows[id].guess=" "+target.toUpperCase().replace("'","’")+" ";
  b.rows[id].guess=target;
 }
 return [editor.decode(one.encode(a)),editor.decode(two.encode(b))];
}
let total=0;
for(const card of books[0].cards){
 const [a,b]=complete(card);
 const n=card.items.length;
 assert.equal(editor.progress(a),n);assert.equal(editor.progress(b),n);
 assert.equal(one.compare(card.code,a,b),undefined);
 assert.equal(editor.compare(card.code,a),undefined);
 const result=editor.compare(card.code,a,b);
 assert.deepEqual([result.matched,result.attempted,result.follow],[n,n,0]);
 for(const row of result.rows)assert.equal(row.a.guess.trim().toLowerCase().replace("’","'"),row.item.target);
 total+=n;
}
assert.equal(total,1803);
const card=sample("P122"),[first,next,third,fourth]=card.items.map(i=>i.id);
const [a,b]=complete(card);
a.rows[first].guess="";assert.equal(editor.compare(card.code,a,b),undefined);
a.rows[first].skip=true;
a.rows[next].guess=b.rows[next].guess="an alternative";
a.rows[third].other="another fit";
a.rows[fourth].guess="different";
b.rows[fourth].flags=["Local speech"];
b.rows[fourth].note="<b>Keep plain text</b>";
const result=editor.compare(card.code,editor.decode(one.encode(a)),editor.decode(two.encode(b)));
assert.equal(result.follow,4);assert.equal(result.attempted,card.items.length-1);
assert.equal(result.matched,card.items.length-3);
assert.deepEqual([...result.rows.slice(0,4).map(r=>r.result)],["Pass","Same alternative","Both named the key","Different suggestions"]);
assert.equal(result.rows[3].b.note,b.rows[fourth].note);
assert.throws(()=>editor.compare(card.code,a,a));
assert.throws(()=>editor.compare(card.code,a,complete(sample("P002"))[1]));
assert.throws(()=>two.decode(one.encode(a)));
assert.throws(()=>one.decode(two.encode(b)));
const original=one.encode(a);
for(const mutate of [
 r=>r.role=0,r=>r.role="1",r=>r.schema="echo-valley-spelling-visits-v3",r=>r.edition+="0",
 r=>r.code="C999",r=>r.code=sample("P002").code,r=>r.rows[first].guess="word",
 r=>r.rows[next].guess="x".repeat(49),r=>r.rows[next].guess=null,r=>r.rows[next].skip=1,
 r=>r.rows[third].guess="",r=>r.rows[next].flags=["bad"],r=>r.rows[next].flags=["Local speech","Local speech"],
 r=>r.rows[next].note="x".repeat(201),r=>r.rows[next].note="a\nb",r=>r.rows[next].answer=true,
 r=>delete r.rows[third],r=>r.rows.extra={},r=>r.player="x"
]){
 const copy=JSON.parse(original);mutate(copy);
 assert.throws(()=>editor.decode(JSON.stringify(copy)));
}
for(const bad of ["{","null","[]",original.replace('"role":1','"role":2,"role":1')," ".repeat(65537)]){
 assert.throws(()=>editor.decode(bad));
}
assert.equal(one.encode(a),original);
console.log("OK: 1,803 paired suggestions, different orders, passes, disagreement, ambiguity, edition and damaged files");
