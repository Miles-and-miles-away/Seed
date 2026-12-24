(()=>{const s=document.querySelector('select.lang'),
secs=document.querySelectorAll('body [lang]:not(option,blockquote)'),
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
pick(asked||(has(saved)?saved:has(n)?n:s.options[0].value));
s.hidden=false;has(h)||document.getElementById(h)?.scrollIntoView({behavior:'instant'});
s.onchange=()=>{pick(s.value);save(s.value);const u=new URL(location);
u.searchParams.set('lang',s.value);if(has(u.hash.slice(1)))u.hash='';
history.replaceState(null,'',u)};
const f=document.querySelector('.filter input');
if(f)f.oninput=()=>{const t=f.value.toLowerCase();
for(const e of document.querySelectorAll('.fact'))
e.hidden=!e.innerText.toLowerCase().includes(t)}})();
