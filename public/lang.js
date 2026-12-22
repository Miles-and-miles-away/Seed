(()=>{const s=document.querySelector('select.lang'),
secs=document.querySelectorAll('body [lang]:not(option,blockquote,.keep)'),
has=l=>[...s.options].some(o=>o.value===l),
save=l=>{try{localStorage.setItem('lang',l)}catch(e){}},
pick=l=>{for(const x of secs)x.hidden=x.lang!==l;s.value=l;
document.documentElement.lang=l;
document.title=document.querySelector('h1').innerText+' - Seed'},
q=new URLSearchParams(location.search).get('lang'),
h=location.hash.slice(1),n=navigator.language.slice(0,2),
asked=has(q)?q:has(h)?h:'';
let saved;try{saved=localStorage.getItem('lang')}catch(e){}
if(asked)save(asked);
const f=document.querySelector('.filter'),i=f?.querySelector('input'),
facts=[...document.querySelectorAll('.fact')],
fold=x=>x.normalize('NFKD').replace(/[\u0300-\u036f]/g,'').toLowerCase(),
shown=e=>{const c=e.cloneNode(true);
for(const x of c.querySelectorAll('[hidden]'))x.remove();
return fold(c.textContent)};
let texts;
const filter=()=>{const t=fold(i.value.trim());texts??=facts.map(shown);
facts.forEach((e,n)=>{e.hidden=!texts[n].includes(t)});
for(const g of document.querySelectorAll('.facts,.group'))
g.hidden=!!t&&!g.querySelector('.fact:not([hidden])');
document.querySelector('.no-match').hidden=facts.some(e=>!e.hidden)};
pick(asked||(has(saved)?saved:has(n)?n:s.options[0].value));
s.hidden=false;has(h)||document.getElementById(h)?.scrollIntoView({behavior:'instant'});
if(f){f.hidden=false;i.oninput=filter;if(i.value)filter()}
s.onchange=()=>{pick(s.value);save(s.value);
texts=null;if(i?.value)filter();const u=new URL(location);
u.searchParams.set('lang',s.value);if(has(u.hash.slice(1)))u.hash='';
history.replaceState(null,'',u)}})();
