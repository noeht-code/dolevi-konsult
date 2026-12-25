const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const {execFileSync}=require('node:child_process'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const build=()=>execFileSync(process.execPath,['tools/build-pwa.cjs'],{encoding:'utf8'}).trim();
const dir=build(),again=build(),base='/dolevi-konsult/';
console.log(dir,again);
const files=new Map();
for(const env of ['','test/','production/']){
 const root=env?dir:'.';
 const icon=n=>(env==='production/'?'icons/clock-1.10.1-':'icons/icon-')+n+'.png';
 for(const file of ['index.html','manifest.webmanifest','sw.js',...[180,192,512].map(icon)]){
  const buf=fs.readFileSync(path.join(root,env,file));
  if(env)assert.deepEqual(buf,fs.readFileSync(path.join(again,env,file)));
  if(file.endsWith('.png')){
   const size=Number(file.match(/-(\d+)\.png$/)[1]);
   assert.deepEqual([buf.readUInt32BE(16),buf.readUInt32BE(20)],[size,size]);
   assert.deepEqual(buf,fs.readFileSync(env==='production/'?'icons/production/clock-'+size+'.png':file));
  }
  files.set(base+env+file,buf);
  if(file==='index.html')files.set(base+env,buf);
  if(env&&file==='manifest.webmanifest'){
   const m=JSON.parse(buf);
   assert.deepEqual(m.icons.map(i=>i.src),[192,512].map(n=>'./'+icon(n)));
   if(env==='production/')assert.ok(m.icons.every(i=>i.purpose==='any'));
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
   if(env){
    await page.setViewportSize({width:390,height:844});
    const prod=env==='production/';
    assert.equal(await page.locator('header .muted').innerText(),prod?'TimeTracker \u00b7 Ej aktiverad':'TimeTracker TEST');
    assert.equal(await page.locator('.app').evaluate(el=>getComputedStyle(el).backgroundColor),prod?'rgb(255, 255, 255)':'rgb(238, 240, 242)');
    const prefix=prod?'./icons/clock-1.10.1-':'./icons/icon-';
    assert.equal(await page.locator('link[rel=apple-touch-icon]').getAttribute('href'),prefix+'180.png');
    assert.ok(await page.evaluate(async prefix=>{
     const cache=await caches.open('timetracker-'+profile+'-1.10.1-1');
     for(const n of [180,192,512]){
      const res=await cache.match(prefix+n+'.png');
      if(!res)return false;
      const image=await createImageBitmap(await res.blob());
      if(image.width!==n||image.height!==n)return false;
     }
     return true;
    },prefix));
   }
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
   invoices();document.querySelector('[data-read-invoice]').click();
   if(!$('issuedInvoiceDetails').innerText.includes('TESTKOPIA'))throw Error('missing test warning');
   await exportInvoicePdf(data.invoices[0]);
   if(!file.name.includes('-test-')||!(await file.text()).includes('TEST / DEMO'))throw Error('test PDF');
   await exportBackup();
   if(!file.name.includes('-test-backup-'))throw Error('test backup');
   return JSON.parse(await file.text());
  });
  assert.equal(testBackup.version,'1.10.1-test.1');
  assert.match(await test.locator('header').innerText(),/TEST/);
  assert.doesNotMatch(await prod.locator('body').innerText(),/test|demo|prototyp/i);
  const result=await prod.evaluate(async ([old,testBackup])=>{
   const check=(ok,msg)=>{if(!ok)throw Error(msg+' '+window.messages)};
   const json=JSON.stringify,stored=()=>localStorage.getItem(storeKey);
   const rejects=fn=>{try{fn()}catch{return}throw Error('accepted unsafe input')};
   check(!stored()&&!data.active&&!data.customers.length&&!data.entries.length&&!data.invoices.length&&!data.appConfig.nextInvoiceNumber,'pristine');
   rejects(()=>validateBackup(testBackup));rejects(()=>validateBackup(old));rejects(()=>validateBackup({...old,format}));
   const day=localDate(new Date()),party={address:'Gata 1',postalCode:'12345',city:'Ort',country:'Sverige'};
   data.company={...party,name:'Syntetisk AB',registeredOffice:'Ort',orgNumber:'123456-7890',vatNumber:'SE123456789001',bankgiro:'123-4567',approvedFtax:true};
   data.customers=[{...party,id:1,name:'Kund AB',address:'Kundgata 2',postalCode:'54321',city:'Stad',paymentDays:30}];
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
   const serviceDay='2025-01-15';data.entries[0].date=serviceDay;save();
   const i=data.invoices[0];invoiceEditor(i.id);
   const clean=()=>check(!/test|demo|illustrativ|ingen giltig|ej giltig/i.test(document.body.innerText),'labels '+document.body.innerText);
   clean();check(/UTKAST – EJ UTFÄRDAD/.test($('invoiceEditor').innerText),'draft');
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
   check(messages.at(-1).startsWith('Faktura 501 utfärdad.'),'success');
   const pdf=originalPdf(i),payment={id:2,amount:2500,note:'',date:day};
   invoices();check($('archiveUsage').innerText.includes('%'),'usage');
   document.querySelector('[data-read-invoice][aria-expanded=false]')?.click();clean();
   check($('issuedInvoiceDetails').innerText.includes('PDF öppnas från arkivet.'),'archive');
   const full={...data,padding:'x'.repeat(4500000)},raw=stored();
   rejects(()=>writeStore(full));check(stored()===raw,'hard limit');
   const revision=storedRevision;
   try{storedRevision='x'.repeat(3600000);check(archiveUsage().includes('migrering'),'early warning')}finally{storedRevision=revision}
   savePayments(i,[payment]);clean();
   const prior=unpack(stored());validateBackup(envelope(prior));
   const undo=document.querySelector('[data-remove-payment]');
   window.confirm=()=>false;undo.click();check(i.payments.length===1,'cancel');
   window.confirm=()=>true;undo.click();clean();
   const current=data.invoices[0],history=current.payments;
   check(json(history[0])===json(payment)&&history[1].reversalOf===2&&history[1].date===day&&
    settlement(current).balance===250000&&paidOre(current)===0&&originalPdf(current)===pdf,'correction');
   check(!document.querySelector('[data-remove-payment]')&&$('issuedInvoiceDetails').innerText.includes('Rättelse av #2'),'history');
   rejects(()=>checkRecovery(prior));rejects(()=>reversePayment(current,2,json(data)));
   for(const patch of [{amount:1},{date:'bad'},{reversalOf:123}]){
    const bad=structuredClone(data);Object.assign(bad.invoices[0].payments[1],patch);rejects(()=>validateBackup(envelope(bad)));
   }
   const twice=structuredClone(data);twice.invoices[0].payments.push({...history[1],id:history[1].id+1,recordedAt:new Date(history[1].id+1).toISOString()});rejects(()=>validateBackup(envelope(twice)));
   savePayments(current,[...history,{...payment,id:4}]);
   const input={invoiceDate:day,allocation:[200000],reason:'Fel',decision:'closed'};
   rejects(()=>issueCredit(current,json(data),{...input,invoiceDate:'2020-01-01'}));
   issueCredit(current,json(data),input);
   check(messages.at(-1).startsWith('Kreditfaktura 502 utfärdad.'),'credit success');
   clean();check($('refundForm')&&!document.querySelector('[data-remove-payment]'),'credit actions');
   rejects(()=>reversePayment(data.invoices[0],4,json(data)));
   const late=structuredClone(data),stamp=Date.parse(late.credits[0].archivedAt)+1000;
   Object.assign(late.invoices[0].payments[1],{id:stamp,recordedAt:new Date(stamp).toISOString()});
   rejects(()=>validateBackup(envelope(late)));
   document.querySelector('[data-read-invoice][aria-expanded=false]')?.click();
   $('issuedInvoiceDetails').querySelector('details').open=true;clean();
   check($('issuedInvoiceDetails').innerText.includes('KREDITFAKTURA'),'credit view');
   check(data.credits[0].invoiceNumber==='502'&&data.credits[0].originalNumber==='501','credit');
   ledgerChange(data.invoices[0],json(data),d=>d.refunds.push({originalId:i.id,id:3,date:day,amount:2500}));
   check(settlement(data.invoices[0]).balance===0,'refund');
   openReceivable(i.id);clean();check($('issuedInvoiceDetails').innerText.includes('Återbetalning'),'refund view');
   const docs=[data.invoices[0],data.credits[0]].map(originalPdf);
   for(const [j,doc] of docs.entries()){
    for(const field of [j?'KREDITFAKTURA NR 502':'FAKTURA NR 501','Syntetisk AB','Gata 1','12345','Ort','Kund AB','Kundgata 2','54321','Stad','Org.nr 123456-7890','Säte Ort','Godkänd för F-skatt','Konsult',serviceDay,j?'(2) Tj':'(2 h) Tj','1 000,00',j?'-2 000,00':'2 000,00',j?'-500,00':'500,00','595.28 841.89',...(j?['Avser faktura','Orsak: Fel']:[])])check(doc.includes(field),'missing '+field+' in '+j);
   }
   for(const doc of docs)check(!/TEST|DEMO|illustrativ/i.test(doc)&&doc.includes(day)&&doc.includes('SE123456789001')&&doc.includes('25 %'),'pdf');
   check(docs[0].includes('ABC')&&docs[0].includes('123-4567')&&docs[0].includes('2 500,00')&&docs[1].includes('-2 500,00')&&docs[1].includes('501'),'fields');
   for(const section of ['settings','invoices']){tab(section);check(!/test|demo|illustrativ/i.test(document.body.innerText),'labels')}
   let file;
   Object.defineProperties(navigator,{canShare:{value:()=>true},share:{value:p=>{file=p.files[0]}}});
   await exportInvoicePdf(data.credits[0]);check(file.name.includes('-production-')&&file.name.endsWith('502.pdf'),'credit filename');
   await exportBackup();check(file.name.includes('-production-backup-'),'backup filename');
   const payload=JSON.parse(await file.text()),bad=structuredClone(payload);
   check(payload.version==='1.10.1','backup version');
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
   check(json(data.invoices[0].payments)===json([...history,{...payment,id:4}])&&originalPdf(data.invoices[0])===pdf,'restored evidence');
   check(!data.active&&data.company.name==='Syntetisk AB','restore gate');
   tab('settings');$('lastUsed').value='502';$('activate').click();check(data.active,'reconciled');
   return {docs,payload:JSON.parse(await file.text()),raw:stored()};
  },[old,testBackup]);
  assert(await test.evaluate(p=>{try{validateBackup(p)}catch{return true}},result.payload));
  await prod.evaluate(()=>localStorage.setItem(clockKey,'2026-01-01T10:00:00Z'));
  await test.evaluate(()=>{
   localStorage.setItem(clockKey,'2026-01-02T10:00:00Z');
   const raw=localStorage.getItem(storeKey);
   tab('settings');$('resetPreview').click();$('resetCancel').click();
   if(localStorage.getItem(storeKey)!==raw||localStorage.getItem(clockKey)!=='2026-01-02T10:00:00Z')throw Error('reset cancel');
  });
  await test.evaluate(()=>{tab('settings');$('resetPreview').click();$('resetSaved').click()});
  await Promise.all([test.waitForEvent('load'),test.click('#resetNow')]);
  assert.deepEqual(await test.evaluate(()=>[localStorage.getItem(clockKey),data.invoices.length,data.appConfig.nextInvoiceNumber,data.invoiceSequence.legacyLast]),[null,0,'','']);
  await prod.reload();
  assert.equal(await prod.evaluate(()=>localStorage.getItem(clockKey)),'2026-01-01T10:00:00Z');
  assert.equal(await prod.evaluate(()=>localStorage.getItem(storeKey)),result.raw);
  assert.deepEqual(await prod.evaluate(async()=>{
   window.renderPdf=()=>{throw Error('renderer changed')};
   return Promise.all([data.invoices[0],data.credits[0]].map(async i=>Array.from(new Uint8Array(await makeInvoicePdf(i).arrayBuffer()),n=>String.fromCharCode(n)).join('')));
  }),result.docs);
  assert.deepEqual(errors,[]);
  console.log('WP06 synthetic release and offline isolation passed');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1}).finally(()=>server.close());
