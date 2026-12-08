const puppeteer=require('puppeteer-core');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const S='/home/sandbox/shots/out/';
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--disable-gpu'],headless:'new'});
const p=await b.newPage();await p.setViewport({width:390,height:844,deviceScaleFactor:2});
const errs=[];p.on('pageerror',e=>errs.push('PAGEERR '+e));
await p.goto('http://localhost:8130/',{waitUntil:'networkidle2',timeout:60000});
await p.evaluate(()=>{try{localStorage.setItem('flutter.ai_notice_v1','true');}catch(e){}});
await p.reload({waitUntil:'networkidle2',timeout:60000});
await sleep(13000);
await p.screenshot({path:S+'ai-pers-chat.png'});
// appbar actions sit on the left in RTL
await p.mouse.click(40,48); await sleep(2500);
await p.screenshot({path:S+'ai-pers-page.png'});
console.log('errs',errs.slice(0,3));
await b.close()})();
