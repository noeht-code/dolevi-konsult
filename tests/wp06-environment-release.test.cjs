const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const {execFileSync}=require('node:child_process'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const build=()=>execFileSync(process.execPath,['tools/build-pwa.cjs'],{encoding:'utf8'}).trim();
const dir=build(),again=build(),base='/dolevi-konsult/';
console.log(dir,again);
const files=new Map();
for(const env of ['','test/','production/']){
 const root=env?dir:'.';
 for(const file of ['index.html','manifest.webmanifest','sw.js',...[180,192,512].map(n=>'icons/icon-'+n+'.png')]){
  const buf=fs.readFileSync(path.join(root,env,file));
  if(env)assert.deepEqual(buf,fs.readFileSync(path.join(again,env,file)));
  files.set(base+env+file,buf);
  if(file==='index.html')files.set(base+env,buf);
  if(env&&file==='manifest.webmanifest'){
   const m=JSON.parse(buf);
   assert.equal(m.name,env==='test/'?'TimeTracker Test':'TimeTracker');
   assert.equal(m.id,base+env);assert.equal(m.scope,m.id);assert.equal(m.start_url,m.id+'index.html');
  }
 }
}
const server=http.createServer((req,res)=>{
 const file=files.get(req.url);
 if(!file){res.writeHead(404);res.end();return}
 res.setHeader('Content-Type',req.url.endsWith('.js')?'application/javascript':req.url.endsWith('png')?'image/png':req.url.endsWith('manifest')?'application/manifest+json':'text/html;charset=utf-8');
 res.end(file);
});
(async()=>{
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
 // Chromium on Windows can write debug.log to its inherited working directory.
 const launchDir=process.cwd();
 process.chdir(require('node:os').tmpdir());
 const browser=await chromium.launch();
 process.chdir(launchDir);
 try{
  const ctx=await browser.newContext(),errors=[];
  const url='http://127.0.0.1:'+server.address().port+base;
  async function open(env){
   const page=await ctx.newPage();
   page.on('pageerror',e=>errors.push(e.message));
   await page.addInitScript(()=>{window.confirm=()=>true;window.alert=m=>(window.messages??=[]).push(m)});
   await page.goto(url+env+'index.html');
   await page.waitForFunction(scope=>navigator.serviceWorker.controller?.scriptURL===scope+'sw.js',url+env);
   return page;
  }
  const legacy=await open('');
  const old=await legacy.evaluate(()=>{
   data.company.name='Synthetic legacy';delete data.environment;
   localStorage.setItem(storeKey,JSON.stringify(data));return {format,data};
  });
  const test=await open('test/'),prod=await open('production/');
  assert.equal(await test.evaluate(d=>validateBackup(d).company.name,old),'Synthetic legacy');
  assert.equal(await test.evaluate(()=>data.company.name),'Synthetic legacy');
  await ctx.setOffline(true);
  for(const [page,expected] of [[legacy,'legacy'],[test,'test'],[prod,'production']]){
   const response=await page.reload();assert(response.fromServiceWorker());
   assert.equal(await page.evaluate(()=>profile),expected);
  }
  assert.equal(await legacy.evaluate(()=>fetch('./production/index.html').then(()=>true,()=>false)),false);
  assert.equal(await prod.evaluate(()=>fetch('../test/index.html').then(()=>true,()=>false)),false);
  assert.equal((await prod.evaluate(()=>caches.keys())).length,3);
  const testBackup=await test.evaluate(async()=>{
   let file;
   Object.defineProperties(navigator,{canShare:{value:()=>true},share:{value:p=>{file=p.files[0]}}});
   data.entries=[{id:1,projectId:1,articleId:101,article:'Tid',quantity:1,unit:'h',price:100,date:localDate(new Date())}];
   data.appConfig.nextInvoiceNumber='501';
   tab('reports');$('makeDraft').click();tab('invoices');invoiceEditor(data.invoices[0].id);$('archiveTest').click();
   await exportInvoicePdf(data.invoices[0]);
   if(!file.name.includes('-test-')||!(await file.text()).includes('TEST / DEMO'))throw Error('test PDF');
   await exportBackup();
   if(!file.name.includes('-test-backup-'))throw Error('test backup');
   return JSON.parse(await file.text());
  });
  const result=await prod.evaluate(async ([old,testBackup])=>{
   const check=(ok,msg)=>{if(!ok)throw Error(msg+' '+window.messages)};
   const json=JSON.stringify,stored=()=>localStorage.getItem(storeKey);
   const rejects=fn=>{try{fn()}catch{return}throw Error('accepted unsafe input')};
   check(!stored()&&!data.active&&!data.customers.length&&!data.entries.length&&!data.invoices.length&&!data.appConfig.nextInvoiceNumber,'pristine');
   rejects(()=>validateBackup(testBackup));rejects(()=>validateBackup(old));rejects(()=>validateBackup({...old,format}));
   const day=localDate(new Date()),party={address:'Gata 1',postalCode:'12345',city:'Ort',country:'Sverige'};
   data.company={...party,name:'Syntetisk AB',registeredOffice:'Ort',orgNumber:'123456-7890',vatNumber:'SE123456789001',bankgiro:'123-4567',approvedFtax:true};
   data.customers=[{...party,id:1,name:'Kund AB',paymentDays:30}];
   data.projects=[{id:1,customerId:1,name:'Projekt',reference:'ABC'}];
   data.articles=[{id:101,name:'Konsult',unit:'h',price:1000}];
   data.entries=[{id:1,projectId:1,articleId:101,article:'Konsult',quantity:2,unit:'h',price:1000,date:day}];
   save();tab('settings');$('openAppConfig').click();
   const config=$('appConfigForm');config.elements.legacyLast.value='500';config.elements.nextInvoiceNumber.value='501';
   config.requestSubmit();$('backCompany').click();
   tab('settings');check(!$('resetPreview'),'reset');
   $('lastUsed').value='499';$('activate').click();check(!data.active,'mismatch');
   $('lastUsed').value='500';$('activate').click();check(data.active,'activate');
   tab('reports');$('makeDraft').click();tab('invoices');
   const i=data.invoices[0];invoiceEditor(i.id);
   const before=stored(),memory=json(data);
   for(const [obj,key,value] of [[data.company,'vatNumber','SE'],[data.company,'bankgiro',''],[data.customers[0],'address',''],[data.customers[0],'country','DK'],[data.company,'name',''],[i,'invoiceDate','2020-01-01'],[i,'vatRate',0],[data.entries[0],'vatRate',12],[data.entries[0],'reverseCharge',true],[data.entries[0],'currency','EUR'],[data.entries[0],'article',''],[data.entries[0],'date','2025-02-31'],[data.entries[0],'quantity',0],[data.entries[0],'price',0],[data.appConfig,'nextInvoiceNumber','507'],[data,'active',false]]){
    const original=obj[key];obj[key]=value;
    try{archiveTestInvoice(i)}catch{}
    if(original===undefined)delete obj[key];else obj[key]=original;
    check(before===stored()&&memory===json(data),'mutation '+key);
   }
   const set=Storage.prototype.setItem;
   Storage.prototype.setItem=()=>{throw Error('quota')};
   try{$('archiveTest').click()}finally{Storage.prototype.setItem=set}
   check(before===stored()&&memory===json(data),'quota');
   const get=Storage.prototype.getItem;
   let justWritten=false;
   Storage.prototype.setItem=function(...args){set.apply(this,args);justWritten=true};
   Storage.prototype.getItem=function(...args){
    if(justWritten){justWritten=false;throw Error('readback interrupted')}
    return get.apply(this,args);
   };
   try{$('archiveTest').click()}finally{Storage.prototype.setItem=set;Storage.prototype.getItem=get}
   check(before===stored()&&memory===json(data),'interrupted');
   $('archiveTest').click();check(i.invoiceNumber==='501'&&i.status==='issued','issue');
   savePayments(i,[{id:2,amount:2500,note:'',date:day}]);
   const input={invoiceDate:day,allocation:[200000],reason:'Fel',decision:'closed'};
   rejects(()=>issueCredit(i,json(data),{...input,invoiceDate:'2020-01-01'}));
   issueCredit(i,json(data),input);
   check(data.credits[0].invoiceNumber==='502'&&data.credits[0].originalNumber==='501','credit');
   ledgerChange(data.invoices[0],json(data),d=>d.refunds.push({originalId:i.id,id:3,date:day,amount:2500}));
   check(settlement(data.invoices[0]).balance===0,'refund');
   const docs=[data.invoices[0],data.credits[0]].map(originalPdf);
   for(const doc of docs)check(!/TEST|DEMO|illustrativ/i.test(doc)&&doc.includes(day)&&doc.includes('SE123456789001')&&doc.includes('25 %'),'pdf');
   check(docs[0].includes('ABC')&&docs[0].includes('123-4567')&&docs[0].includes('2 500,00')&&docs[1].includes('-2 500,00')&&docs[1].includes('501'),'fields');
   for(const section of ['settings','invoices']){tab(section);check(!/test|demo|illustrativ/i.test(document.body.innerText),'labels')}
   let file;
   Object.defineProperties(navigator,{canShare:{value:()=>true},share:{value:p=>{file=p.files[0]}}});
   await exportInvoicePdf(data.credits[0]);check(file.name.includes('-production-')&&file.name.endsWith('502.pdf'),'credit filename');
   await exportBackup();check(file.name.includes('-production-backup-'),'backup filename');
   const payload=JSON.parse(await file.text()),bad=structuredClone(payload);
   bad.data.credits[0].pdfArchive.base64+='x';rejects(()=>validateBackup(bad));
   rejects(()=>checkRecovery(unpack(before)));
   rejects(()=>unpack(stored().replace('Syntetisk','Altered')));
   data.company.name='Changed';save();tab('invoices');
   for(const invalid of [old,testBackup,bad,{...payload,check:'bad'}]){
    const before=stored();
    await prepareRestore({target:{files:[new File([json(invalid)],'invalid.json')]}});
    check(!$('restoreNow')&&stored()===before,'unsafe restore');
   }
   await prepareRestore({target:{files:[file]}});$('restoreConfirm').click();$('restoreNow').click();
   check(!data.active&&data.company.name==='Syntetisk AB','restore gate');
   tab('settings');$('lastUsed').value='502';$('activate').click();check(data.active,'reconciled');
   return {docs,payload:JSON.parse(await file.text()),raw:stored()};
  },[old,testBackup]);
  assert(await test.evaluate(p=>{try{validateBackup(p)}catch{return true}},result.payload));
  await test.evaluate(()=>{tab('settings');$('resetPreview').click();$('resetSaved').click()});
  await Promise.all([test.waitForEvent('load'),test.click('#resetNow')]);
  await prod.reload();
  assert.equal(await prod.evaluate(()=>localStorage.getItem(storeKey)),result.raw);
  assert.deepEqual(await prod.evaluate(async()=>{
   window.renderPdf=()=>{throw Error('renderer changed')};
   return Promise.all([data.invoices[0],data.credits[0]].map(async i=>Array.from(new Uint8Array(await makeInvoicePdf(i).arrayBuffer()),n=>String.fromCharCode(n)).join('')));
  }),result.docs);
  assert.deepEqual(errors,[]);
  console.log('WP06 synthetic release and offline isolation passed');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1}).finally(()=>server.close());
