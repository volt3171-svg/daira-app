const puppeteer=require('puppeteer-core');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const S='/home/sandbox/shots/out/';
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--disable-gpu'],headless:'new'});
const p=await b.newPage(); const errs=[];
p.on('pageerror',e=>errs.push('PAGEERR '+e)); p.on('console',m=>{if(m.type()==='error')errs.push('C '+m.text().slice(0,120))});
await p.setViewport({width:390,height:844,deviceScaleFactor:2});
await p.goto('http://localhost:8141/',{waitUntil:'networkidle2',timeout:60000});
await sleep(12000);
await p.screenshot({path:S+'app-invite.png'});
console.log('app errs',errs.slice(0,3));
// admin
const q=await b.newPage();
await q.setViewport({width:390,height:844,deviceScaleFactor:2});
await q.goto('https://dayra-admin-ea0783.surge.sh/',{waitUntil:'networkidle0',timeout:60000});
await q.evaluate(()=>{document.getElementById('e').value='adm9@example.com';document.getElementById('p').value='Passw0rd!x';});
await q.click('#go');
await q.waitForSelector('nav a[data-p="invites"]',{timeout:20000});
await q.click('nav a[data-p="invites"]'); await sleep(2500);
await q.screenshot({path:S+'admin-invites-phone.png'});
await q.setViewport({width:1200,height:900,deviceScaleFactor:1.5}); await sleep(2000);
await q.screenshot({path:S+'admin-invites-wide.png'});
console.log('done');
await b.close()})();
