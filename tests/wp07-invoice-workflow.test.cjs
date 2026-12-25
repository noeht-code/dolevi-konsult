const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const html=require('node:fs').readFileSync('index.html');
(async()=>{
 const dir=require('node:child_process').execFileSync(process.execPath,['tools/build-pwa.cjs'],{encoding:'utf8'}).trim();
 process.chdir(require('node:os').tmpdir());
 const browser=await chromium.launch();
 try{
  for(const env of ['test','production']){
   const read=file=>require('node:fs').readFileSync(require('node:path').join(dir,env,file),'utf8');
   assert.ok(read('sw.js').includes("PREFIX+'1.10.0-1'"));
   const body=read('index.html').replace('const archiveLimit=','let archiveLimit=');
   const version=env==='test'?'1.10.0-test.1':'1.10.0';
   assert.ok(body.includes('class="pill">'+version+'</span>')&&body.includes("version:'"+version+"'"));
   const p=await browser.newPage({serviceWorkers:'block'});
   p.on('pageerror',e=>errors.push(e.message));
   await p.route('**/*',r=>r.fulfill({contentType:'text/html',body}));
   await p.goto('http://localhost/dolevi-konsult/'+env+'/');
   const expected=await p.evaluate(async env=>{
    const check=(v,m)=>{if(!v)throw Error(env+' '+m+' '+messages.join())};
    const messages=[],json=JSON.stringify,stored=()=>localStorage.getItem(storeKey);
    window.alert=m=>messages.push(m);window.confirm=()=>true;
    check(environment===env&&storeKey===(production?'timetracker-production-v1':'dolevi-demo-v01'),'identity');
    const party={address:'Gata 1',postalCode:'12345',city:'Ort',country:'Sverige'};
    data.company={...party,name:'Syntetisk AB',registeredOffice:'Ort',orgNumber:'123456-7890',vatNumber:'SE123456789001',bankgiro:'123-4567',approvedFtax:true};
    data.customers=[{...party,id:1,name:'Kund AB',paymentDays:30,orgNumber:'111111-1111'},{id:2,name:'Annan AB'}];
    data.projects=[{id:1,customerId:1,name:'Projekt',reference:'ABC',hourlyPrice:null}];
    data.articles=[{id:101,name:'Konsult',unit:'h',price:1000}];
    data.entries=[];
    data.appConfig.nextInvoiceNumber='111';
    if(production){
     data.appConfig.nextInvoiceNumber='';save();tab('settings');$('openAppConfig').click();
     const config=$('appConfigForm');config.elements.legacyLast.value='110';config.elements.nextInvoiceNumber.value='111';
     config.requestSubmit();$('backCompany').click();tab('settings');$('lastUsed').value='110';$('activate').click();
     check(data.active,'activate');
    }
    const old=structuredClone(data),day=localDate(new Date());
    data.entries=[{id:1,projectId:1,articleId:101,article:'Konsult',quantity:2,unit:'h',price:1000,date:day}];
    tab('reports');$('makeDraft').click();tab('invoices');invoiceEditor(data.invoices[0].id);
    $('previewInvoice').click();$('archiveTest').click();
    check(data.invoices[0].invoiceNumber==='111','issue');
    archiveLimit=Math.ceil((stored().length+10)/.8);
    invoices();document.querySelector('[data-read-invoice]').click();
    const warning=()=>$('archiveUsage').innerText.includes('migrering');
    check(!warning(),'early');
    const form=$('paymentForm');form.elements.amount.value='100';form.requestSubmit();
    check(warning()&&$('issuedInvoiceDetails').previousElementSibling.dataset.readInvoice,'capacity');
    archiveLimit=4500000;
    issueCredit(data.invoices[0],json(data),{invoiceDate:day,reason:'Fel',decision:'closed',allocation:[200000]});
    const refund=$('refundForm');refund.elements.amount.value='100';refund.requestSubmit();
    check(data.refunds.length===1&&data.invoices[0].payments.length===1&&data.appConfig.nextInvoiceNumber==='113','ledger');
    Object.assign(data.customers[0],{name:'Fel AB',address:'Ny gata'});save();invoices();
    const before=stored(),memory=json(data),unchanged=()=>check(before===stored()&&memory===json(data),'mutation');
    const load=async(d,e=environment)=>prepareRestore({target:{files:[new File([json({...envelope(d),environment:e,check:checksum(json(d))})],'old.json')]}});
    const choice=()=>document.querySelector('[data-field="name"]');
    await load(old,production?'test':'production');check(!choice()&&!$('restoreNow'),'environment');
    for(const patch of [{orgNumber:'222222-2222'},{name:' annan AB '}]){
     const bad=structuredClone(old);Object.assign(bad.customers[0],patch);await load(bad);check(!choice(),'conflict');unchanged();
    }
    await load(old);check(choice()&&!$('restoreNow'),'pre-111 '+$('restorePreview').innerText);
    const apply=()=>$('addSelected').click();
    apply();unchanged();choice().click();window.confirm=()=>false;apply();unchanged();
    window.confirm=()=>true;
    const write=Storage.prototype.setItem;Storage.prototype.setItem=()=>{throw Error('quota')};
    try{apply()}finally{Storage.prototype.setItem=write}
    unchanged();
    const result=JSON.parse(memory);result.customers[0].name='Kund AB';
    apply();check(json(data)===json(result)&&stored()!==before,'restore');
    for(const doc of [data.invoices[0],data.credits[0]]){
     const pdf=originalPdf(doc),pages=pdf.match(/\/Type\s*\/Page\b/g);
     check(pages&&pdf.includes('595.28 841.89')&&(pdf.match(/TEST \/ DEMO/g)||[]).length===(production?0:pages.length),'page markings');
    }
    return [json(result),originalPdf(data.invoices[0]),originalPdf(data.credits[0])];
   },env);
   await p.reload();
   assert.deepEqual(await p.evaluate(()=>[JSON.stringify(data),originalPdf(data.invoices[0]),originalPdf(data.credits[0])]),expected);
   await p.close();
  }
  const page=await browser.newPage({viewport:{width:320,height:740},serviceWorkers:'block'});
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.route('**/*',r=>r.fulfill({contentType:'text/html',body:html}));
  await page.goto('http://localhost/');
  const backup=await page.evaluate(async()=>{
   const check=(v,m)=>{if(!v)throw Error(m)};
   const json=JSON.stringify,stored=()=>localStorage.getItem(storeKey);
   window.alert=()=>{};window.confirm=()=>true;
   const numbers=['101','110','99','111','109','100',null,'old'];
   const rows=numbers.map((invoiceNumber,id)=>({invoiceNumber,id,invoiceDate:'2026-01-0'+(id+1)}));
   check(orderedDocuments(rows,'desc').map(x=>x.invoiceNumber).join()==='111,110,109,101,100,99,old,','numeric fallback');
   check(orderedDocuments(rows,'asc')[0].invoiceNumber==='99'&&orderedDocuments(rows,'dateDesc')[0].id===7&&orderedDocuments(rows,'dateAsc')[0].id===0,'sort');
   data.appConfig.nextInvoiceNumber='111';
   const old=structuredClone(data);
   old.customers.push({id:42,name:'Extra AB'});old.projects.push({id:43,name:'Extra projekt',customerId:42});
   data.entries=[{id:1789222333444,projectId:1,articleId:101,article:'Arbetstid',quantity:2,unit:'timmar',price:40000,date:localDate(new Date())}];
   tab('reports');$('makeDraft').click();tab('invoices');invoiceEditor(data.invoices[0].id);
   $('previewInvoice').click();
   const bytes=async link=>Array.from(new Uint8Array(await (await fetch(link.href)).arrayBuffer()),n=>String.fromCharCode(n)).join('');
   check((await bytes($('draftPdf'))).includes('UTKAST')&&!data.invoices[0].invoiceNumber,'draft');
   $('archiveTest').click();
   const before=stored(),original=data.invoices[0],pdf=originalPdf(original);
   check(pdf.includes('Säte')&&pdf.includes('VAT')&&pdf.includes('595.28 841.89')&&/1 0 0 1 [\d.]+ [12]\d\d\.\d Tm \(Att betala/.test(pdf),'footer geometry');
   const prepare=d=>prepareRestore({target:{files:[new File([json(envelope(d))],'test.json')]}});
   await prepare(old);
   check(!$('restoreNow')&&$('restorePreview').textContent.includes('Saknas i kopian · 111'),'pre-111');
   const choices=document.querySelectorAll('[data-choice]');
   choices[1].click();$('addSelected').click();check(before===stored(),'orphan');
   choices[0].click();window.confirm=()=>false;$('addSelected').click();check(before===stored(),'cancel');
   window.confirm=()=>true;
   const write=Storage.prototype.setItem;Storage.prototype.setItem=()=>{throw Error('quota')};
   $('addSelected').click();Storage.prototype.setItem=write;check(before===stored()&&data.customers.length===2,'quota');
   $('addSelected').click();check(data.projects.at(-1).id===43&&originalPdf(data.invoices[0])===pdf&&data.appConfig.nextInvoiceNumber==='112','selective');
   const change=(id,v)=>{const el=$(id);el.value=v;el.dispatchEvent(new Event('change'))};
   change('docView','compact');invoices();check($('docView').value==='compact','view');
   const header=document.querySelector('[data-read-invoice]');
   check(!$('printArchived')&&header.scrollWidth<=header.clientWidth,'collapsed');
   header.click();check(header.nextElementSibling===$('issuedInvoiceDetails')&&await bytes($('readPdf'))===pdf,'inline archived bytes');
   header.click();check(!$('issuedInvoiceDetails'),'toggle');
   header.click();
   const shared=[];let downloads=0;
   HTMLAnchorElement.prototype.click=()=>downloads++;
   Object.defineProperties(navigator,{canShare:{value:()=>true},share:{value:async p=>{shared.push(p);if(shared.length>2)throw new DOMException('cancel','AbortError')}}});
   for(let j=0;j<2;j++){await exportBackup();await exportInvoicePdf(data.invoices[0])}
   check(shared.length===4&&!downloads&&shared.every(p=>Object.keys(p).join()==='files'&&p.files.length===1)&&shared[0].files[0].name.endsWith('.json')&&shared[1].files[0].name.endsWith('.pdf'),'single file');
   issueCredit(data.invoices[0],json(data),{invoiceDate:original.invoiceDate,reason:'Fel',decision:'closed',allocation:[8000000]});
   check($('issuedInvoiceList').firstChild.dataset.readCredit&&$('issuedInvoiceDetails').previousElementSibling.dataset.readInvoice,'credit context');
   change('docType','credit');check(!document.querySelector('[data-read-invoice]'),'type');
   document.querySelector('[data-read-credit]').click();check(await bytes($('readPdf'))===originalPdf(data.credits[0]),'credit pdf');
   $('toOriginal').click();check($('issuedInvoiceDetails').previousElementSibling.dataset.readInvoice,'link');
   change('invoiceStatusFilter','credit');check(document.querySelectorAll('.docHeader').length===1,'status');
   localStorage.setItem(storeKey,'{broken');
   return json(envelope(data));
  });
  await page.reload();
  await page.evaluate(async backup=>{
   const load=body=>prepareRestore({target:{files:[new File([body],'copy.json')]}});
   if(await (await fetch($('rawEvidence').href)).text()!=='{broken')throw Error('raw');
   await load(JSON.stringify({...JSON.parse(backup),environment:'production'}));
   if($('restoreNow'))throw Error('environment');
   await load(backup);
   if(!$('restoreNow')||localStorage.getItem(storeKey)!=='{broken')throw Error('inspection');
   window.alert=()=>{};window.confirm=()=>true;
   Storage.prototype.setItem=()=>{throw Error('quota')};
   $('restoreConfirm').click();$('restoreNow').click();
   if(localStorage.getItem(storeKey)!=='{broken')throw Error('raw lost');
  },backup);
  const fresh=await browser.newPage({serviceWorkers:'block'});
  await fresh.route('**/*',r=>r.fulfill({contentType:'text/html',body:html}));
  await fresh.goto('http://localhost/');
  await fresh.evaluate(async backup=>{
   tab('invoices');window.alert=()=>{};window.confirm=()=>true;
   await prepareRestore({target:{files:[new File([backup],'fresh.json')]}});
   if(!$('restorePreview').textContent.includes('Okänd historik'))throw Error('fresh warning');
   $('restoreConfirm').click();$('restoreNow').click();
   if(data.appConfig.nextInvoiceNumber!=='113'||!originalPdf(data.credits[0]))throw Error('fresh restore');
  },backup);
  assert.deepEqual(errors,[]);
  console.log('WP07 register, PDF, export and recovery passed');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
