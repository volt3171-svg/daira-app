const puppeteer=require('puppeteer-core');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const S='/home/sandbox/shots/out/';
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--disable-gpu'],headless:'new'});
const p=await b.newPage();await p.setViewport({width:390,height:844,deviceScaleFactor:2});
await p.goto('http://localhost:8130/',{waitUntil:'networkidle2',timeout:60000});
await sleep(14000);
await p.screenshot({path:S+'persona-page.png'});
await b.close()})();
