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
  await page.evaluate(async()=>{
   const check=(ok,msg)=>{if(!ok)throw Error(msg)};
   const rejects=fn=>{try{fn()}catch{return}throw Error('Expected rejection '+fn)};
   const json=JSON.stringify,stored=()=>localStorage.getItem(storeKey);
   const pdf=async i=>new TextDecoder('latin1').decode(await makeInvoicePdf(i).arrayBuffer());
   const payload=d=>({format:'dolevi-demo-backup',data:d});
   const day=localDate(new Date());
   const messages=[];
   window.confirm=()=>true;window.alert=m=>messages.push(m);
   data.company.name='Original Seller';
   data.customers[0].name='Original Buyer';
   data.entries=[30000,50000].map((price,j)=>({id:j+1,price,quantity:1,projectId:1,articleId:101,article:'Work',unit:'timmar',date:day}));
   data.appConfig.nextInvoiceNumber='101';
   function issue(){
    tab('reports');$('makeDraft').click();tab('invoices');
    const draft=data.invoices.find(x=>x.status==='draft');
    invoiceEditor(draft.id);$('archiveTest').click();
    check(draft.status==='issued','archive '+messages);
    return draft;
   }
   const original=issue(),first=()=>data.invoices[0];
   const frozen=await pdf(original);
   const input=(allocation,decision='')=>({allocation,decision,reason:'Correction',invoiceDate:day});
   const partial=input([1600000,0]),full=input([3000000,5000000],'closed');
   const pay=amount=>({id:1,date:day,amount,note:'historical'});
   for(const [paid,all,refund,expected] of [[0,true,0,0],[0,false,0,80000],[40000,false,0,40000],[40000,true,0,-40000],[100000,false,0,-20000],[100000,true,0,-100000],[100000,true,100000,0]]){
    const d=structuredClone(data),i=d.invoices[0];
    if(paid)i.payments=[pay(paid)];
    d.credits=[buildCredit(d,i,all?full:partial,'102',new Date().toISOString())];
    d.appConfig.nextInvoiceNumber='103';
    d.refunds=refund?[{id:2,originalId:i.id,date:day,amount:refund}]:[];
    validateBackup(payload(d));
    check(settlement(i,d).balance===expected*100,'settlement '+expected);
    if(all)check(d.entries.every(e=>e.invoiceId===i.id),'closed');
   }
   for(const version of ['1.8.4','1.9.7']){
    const d=structuredClone(data),i=d.invoices[0];
    delete i.originalRequired;delete i.pdfArchive;delete i.calculationVersion;delete i.vatRate;delete i.archiveSnapshot.amounts;
    if(version==='1.8.4'){delete d.appConfig;delete d.invoiceSequence}
    else i.payments=[pay(40000)];
    check(json(validateBackup({...payload(d),version}))===json(d),'legacy '+version);
    check(buildCredit(d,i,full,'102',day).archiveSnapshot.amounts.grossOre===-10000000,'legacy amount');
   }
   // Legacy 2.6 öre net and 3.25 gross both round to 3. A 2 öre
   // partial must leave 1 öre gross for the final credit.
   {
    const d=structuredClone(data),i=d.invoices[0];
    delete i.originalRequired;delete i.pdfArchive;delete i.calculationVersion;delete i.vatRate;delete i.archiveSnapshot.amounts;
    Object.assign(i.archiveSnapshot.entries[0],{quantity:.26,price:.1});
    i.archiveSnapshot.entries[1].price=0;
    d.credits=[buildCredit(d,i,input([2,0]),'102',day)];
    check(buildCredit(d,i,input([1,0],'closed'),'103',day).archiveSnapshot.amounts.grossOre===-1,'legacy VAT cap');
   }
   original.payments=[pay(100000)];
   data.company.name='Changed';data.customers[0].name='Changed';data.appConfig.vatRate='6';save();
   const history=json(original),before=stored();
   openReceivable(original.id);$('newCredit').click();$('allCredit').click();$('cancelCredit').click();
   check(before===stored()&&json(data)===before,'cancel');
   const attempt=x=>issueCredit(first(),json(data),x);
   for(const x of [input([3000001,0]),input([3000000,5000001]),input([0,0]),input(full.allocation),{...partial,reason:' '},{...partial,invoiceDate:'2026-02-31'}])rejects(()=>attempt(x));
   const set=Storage.prototype.setItem;
   Storage.prototype.setItem=()=>{throw Error('quota')};
   try{rejects(()=>attempt({...full,decision:'return'}))}finally{Storage.prototype.setItem=set}
   check(before===stored()&&json(data)===before,'quota rollback');
   localStorage.setItem(storeKey,before+' ');rejects(()=>attempt(partial));
   check(stored()===before+' ','stale storage');localStorage.setItem(storeKey,before);
   $('newCredit').click();
   const f=$('creditForm');f.elements.reason.value='Correction';f.querySelector('[name=net]').value='16000';
   f.requestSubmit();check(stored()===before,'review');$('archiveCredit').click();
   check(data.credits?.length===1,'credit '+messages);
   rejects(()=>issueCredit(original,before,partial));
   rejects(()=>attempt(input([1400001,0])));
   rejects(()=>checkNumber(data,'0102'));
   const staleNumber=structuredClone(data);
   staleNumber.appConfig.nextInvoiceNumber='102';
   rejects(()=>validateBackup(payload(staleNumber)));
   const c=data.credits[0],documentText=await pdf(c);
   for(const s of ['KREDITFAKTURA NR 102','101','Original Seller','Original Buyer','Correction','-20 000,00','-4 000,00','25 %'])check(documentText.includes(s),s);
   attempt(input([1,0]));
   attempt(input([1399999,5000000],'return'));
   check(data.entries.every(e=>!e.invoiceId)&&receivableRemaining(first())===-100000,'return');
   rejects(()=>attempt(full));
   const refund=$('refundForm');refund.elements.amount.value='100000';refund.requestSubmit();
   check(data.refunds.length===1&&receivableRemaining(first())===0,'refund');
   data.entries[0].price=1;
   const second=issue();
   check(second.invoiceNumber==='105'&&second.vatRate===6&&data.entries.every(e=>e.invoiceId===second.id),'rebill');
   check(json(first())===history&&await pdf(first())===frozen,'original');
   const round=JSON.parse(stored());
   for(const mutate of [d=>d.refunds[0].amount+=.01,d=>d.credits[0].originalId++,d=>d.credits[0].archiveSnapshot.amounts.grossOre--,d=>d.credits[1].invoiceNumber='102',d=>d.credits[0].archiveHtml='',d=>d.entries[0].invoiceId=original.id]){
    const bad=structuredClone(round);mutate(bad);rejects(()=>validateBackup(payload(bad)));
   }
   const file=new File([json(payload(round))],'backup.json');
   const prior=first();
   await prepareRestore({target:{files:[file]}});$('restoreConfirm').checked=true;$('restoreConfirm').dispatchEvent(new Event('change'));$('restoreNow').click();
   check(json(data)===json(round)&&first()!==prior&&await pdf(first())===frozen&&await pdf(data.credits[0])===documentText,'restore');
   rejects(()=>attempt(full));
   const next=data.invoices[1];
   issueCredit(next,json(data),input(next.archiveSnapshot.amounts.lines.map(l=>l.netOre),'closed'));
   check(data.credits.at(-1).vatRate===6&&data.entries.every(e=>e.invoiceId===next.id),'full closed');
   tab('reports');
   check(!$('makeDraft')||$('makeDraft').disabled,'closed entries unavailable');
  });
  assert.deepEqual(errors,[]);
  console.log('WP-03 Chromium T07–T13 passed');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
