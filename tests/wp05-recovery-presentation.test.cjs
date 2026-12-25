const {chromium}=require('playwright');
const fs=require('node:fs');
const assert=require('node:assert/strict');

(async()=>{
 // Chromium on Windows can write debug.log to its inherited working directory.
 const launchDir=process.cwd();
 process.chdir(require('node:os').tmpdir());
 const browser=await chromium.launch();
 process.chdir(launchDir);
 try{
  const page=await browser.newPage({serviceWorkers:'block'});
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.route('**/*',r=>r.fulfill({contentType:'text/html',body:fs.readFileSync('index.html')}));
  await page.goto('http://localhost/');
  await page.evaluate(()=>{
   window.alert=msg=>console.log(msg);
   window.confirm=()=>true;
   data.company.name='Åström Örebro';
   data.customers[0].name='Müller – 東京';
   data.projects[0].reference='REFERENS-'+ 'W'.repeat(120);
   data.entries=[{id:1789222333444,projectId:1,articleId:101,article:'Rådgivning '+ 'W'.repeat(80),quantity:2,unit:'h',price:40000,date:localDate(new Date()),comment:'Bilaga '+ 'W'.repeat(4000)+' SLUT'}];
   data.appConfig.nextInvoiceNumber='601';
   tab('reports');$('makeDraft').click();tab('invoices');invoiceEditor(data.invoices[0].id);
   $('invoiceForm').elements.attachReport.checked=true;
   $('previewInvoice').click();
  });
  async function mobile(selector){
   for(const width of [320,375,402]){
    await page.setViewportSize({width,height:780});
    await page.evaluate(selector=>{
     document.documentElement.style.fontSize='120%';
     const box=el=>el.getBoundingClientRect();
     const controls=[...document.querySelectorAll('form input:not([type=checkbox]),form select,form button')].filter(e=>e.offsetWidth&&e.closest('#invoices'));
     const sheet=document.querySelector(selector);
     if(!sheet||!controls.some(e=>e.type==='date'))throw Error('missing preview/date');
     for(const el of [...controls,sheet,...sheet.querySelectorAll('td,th,.invoice-meta strong,.invoice-comment')]){
      if(box(el).right>innerWidth+1||box(el).left<0||el.scrollWidth>el.clientWidth+1||el.scrollHeight>el.clientHeight+1)throw Error('overflow '+innerWidth+' '+el.outerHTML.slice(0,100));
     }
     for(const a of controls)for(const b of controls)if(a!==b&&box(a).left<box(b).right&&box(a).right>box(b).left&&box(a).top<box(b).bottom&&box(a).bottom>box(b).top)throw Error('overlap');
     if(document.documentElement.scrollWidth>innerWidth)throw Error('page overflow');
    },selector);
   }
  }
  await mobile('#invoicePreview .invoice-sheet');
  await page.evaluate(()=>{
   $('archiveTest').click();
   const i=data.invoices[0];
   savePayments(i,[{id:1,date:i.invoiceDate,amount:40000,note:''}]);
   window.before=JSON.stringify(data);
   $('newCredit').click();
   $('creditForm').elements.reason.value='Ändring '+ 'Ö'.repeat(130);
   $('creditForm').querySelector('[name=net]').value='16000';
   $('creditForm').requestSubmit();
  });
  await mobile('#creditReview .invoice-sheet');
  const backup=await page.evaluate(async()=>{
   const check=(v,m)=>{if(!v)throw Error(m)};
   const first=()=>data.invoices[0],balance=()=>settlement(first()).balance;
   const pdf=async i=>new TextDecoder('latin1').decode(await makeInvoicePdf(i).arrayBuffer());
   const frozen=await pdf(first());
   $('archiveCredit').click();check(balance()===4000000,'partial');
   issueCredit(first(),JSON.stringify(data),{invoiceDate:first().invoiceDate,reason:'Avslut',decision:'closed',allocation:[6400000]});
   check(balance()===-4000000,'returnable');
   openReceivable(first().id);$('refundForm').elements.amount.value='40000';$('refundForm').requestSubmit();
   check(balance()===0&&JSON.stringify(first())===JSON.stringify(JSON.parse(before).invoices[0]),'original');
   document.querySelector('[data-read-invoice]').click();
   check(document.querySelectorAll('[data-credit-pdf]').length===2&&document.querySelectorAll('#issuedInvoiceDetails details').length===2&&$('issuedInvoiceList').innerText.includes('Krediterat'),'links');
   const docs=[frozen,...await Promise.all(data.credits.map(pdf))];
   for(const [j,doc] of docs.entries()){
    for(const text of ['/MediaBox [0 0 595.28 841.89]','Åström','BI /W','Benämning','À-pris',['100 000,00 kr','-20 000,00 kr','-80 000,00 kr'][j]])check(doc.includes(text),text);
    check(!doc.includes('1789222333444')&&doc.includes('NR '+(601+j)),'identity');
    const positions=[...doc.matchAll(/1 0 0 1 ([\d.]+) ([\d.]+) Tm/g)];
    check(positions.length>15&&positions.every(([,x,y])=>x>=42&&x<554&&y>=28&&y<=800),'page bounds');
    check(new Set(positions.map(m=>m[1])).size>8,'columns');
    check(doc.slice(Number(doc.match(/startxref\s+(\d+)/)[1])).startsWith('xref'),'offset');
   }
   check(frozen.includes('REFERENS-')&&frozen.includes('SLUT')&&frozen.includes('Sida 3 av')&&docs[1].includes('Ändring'),'continuation');
   const file=d=>new File([JSON.stringify({format:'dolevi-demo-backup',data:d})],'test.json');
   const prepare=f=>prepareRestore({target:{files:[f]}});
   const saved=localStorage.getItem(storeKey);
   await prepare(file(JSON.parse(before)));
   check($('recoveryDiagnosis')&&!$('restoreNow')&&saved===localStorage.getItem(storeKey),'inspect');
   const legacy=JSON.parse(before);delete legacy.invoices[0].pdfVersion;
   legacy.refunds=[];legacy.credits=[buildCredit(legacy,legacy.invoices[0],data.credits[0],'602',data.credits[0].archivedAt,1)];
   legacy.appConfig.nextInvoiceNumber='603';
   validateBackup({format:'dolevi-demo-backup',data:legacy});
   check((await pdf(legacy.credits[0])).includes('-20000,00'),'legacy');
   window.externalCopy=file(data);
   await prepare(externalCopy);$('restoreConfirm').click();$('restoreNow').click();
   check(JSON.stringify(await Promise.all([first(),...data.credits].map(pdf)))===JSON.stringify(docs),'roundtrip');
   tab('settings');$('resetPreview').click();$('resetCancel').click();
   $('resetPreview').click();$('resetSaved').click();window.confirm=()=>false;$('resetNow').click();
   check(saved===localStorage.getItem(storeKey)&&JSON.stringify(data)===saved,'cancel');
   localStorage.setItem('other',saved);window.confirm=()=>true;
   return await externalCopy.text();
  });
  await Promise.all([page.waitForEvent('load'),page.click('#resetNow')]);
  assert.equal(await page.evaluate(()=>localStorage.getItem('other')),JSON.stringify(JSON.parse(backup).data));
  assert.equal(await page.evaluate(()=>{
   tab('settings');tab('invoices');validateBackup({format:'dolevi-demo-backup',data});
   return ['customers','projects','articles','entries','invoices','credits','refunds'].every(k=>!data[k].length)&&!data.appConfig.nextInvoiceNumber&&!data.invoiceSequence.legacyLast;
  }),true);
  assert.deepEqual(errors,[]);
  console.log('WP-05 synthetic recovery, settlement, A4 and mobile passed');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
