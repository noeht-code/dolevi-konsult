const assert=require('node:assert/strict');
const fs=require('node:fs');
const {chromium}=require('playwright');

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
  await page.route('**/*',route=>route.fulfill({contentType:'text/html',body:fs.readFileSync('index.html')}));
  await page.goto('http://localhost/');
  await page.evaluate(async()=>{
   const check=(ok,msg)=>{if(!ok)throw Error(msg)};
   const alerts=[];
   window.alert=msg=>alerts.push(msg);
   window.confirm=()=>true;
   const stored=()=>localStorage.getItem('dolevi-demo-v01');
   const row=(quantity,price,id=1)=>({quantity,price,id,projectId:1,articleId:101,article:'Work',unit:'timmar',date:localDate(new Date())});
   for(const [q,p,r,n,v] of [[2,100,25,20000,5000],[.49,.01,25,0,0],[.5,.01,25,1,0],
       [1.5,.01,25,2,1],[1,.25,6,25,2],[1,1,12,100,12],[1,1,0,100,0],[1.25,8.04,25,1005,251]]){
    const a=calculate([row(q,p)],r);
    check(a.netOre===n&&a.vatOre===v&&a.grossOre===n+v,'rounding '+q+' at '+r);
   }
   function unchanged(action,msg){
    const before=stored(),memory=JSON.stringify(data),count=alerts.length;
    action();
    check(before===stored()&&memory===JSON.stringify(data)&&alerts.length>count,msg);
   }
   data.entries=[row(1,6000000000),row(1,1,2)];
   save();
   for(const id of [null,2]){
    entryEditor(id);
    for(const [q,p] of [[2,6000000000],[1,5000000000],[10000001,0],[1,.001]]){
     $('entryQuantity').value=q;
     $('entryPrice').value=p;
     unchanged(()=>$('ef').dispatchEvent(new Event('submit',{cancelable:true})),'entry validation '+id+' '+q+' '+p);
    }
   }
   data.entries=[{...row(1,1),draftId:3}];
   data.appConfig.nextInvoiceNumber='123';
   const bad={id:3,status:'draft',customerId:1,entryIds:[1,2]};
   data.invoices=[bad];
   tab('invoices');
   for(const ids of [[1,2],[1,1]]){
    bad.entryIds=ids;
    save();
    unchanged(()=>invoiceEditor(3),'invalid editor');
    unchanged(()=>archiveTestInvoice(bad),'invalid archive');
   }
   function issue(rows,rate){
    data.invoices=[];
    data.entries=rows;
    data.appConfig.vatRate=String(rate);
    tab('reports');
    check($('rSummary').textContent.includes(money(netSek(rows))),'report');
    $('makeDraft').click();
    const i=data.invoices[0];
    data.appConfig.vatRate='6';
    tab('invoices');
    invoiceEditor(i.id);
    check(invoiceNet(i)===netSek(rows)&&i.vatRate===rate,'draft');
    $('invoiceForm').elements.attachReport.checked=true;
    $('archiveTest').click();
    check(i.status==='issued'&&new DOMParser().parseFromString(i.archiveHtml,'text/html').querySelector('.grand').textContent.includes(money(receivableTotal(i))),'archive');
    return i;
   }
   const zero=issue([row(.49,.01)],25);
   zero.dueDate='2000-01-01';
   openReceivable(zero.id);
   check(receivableStatus(zero)==='Betald'&&!$('paymentForm')&&receivableRemaining(zero)===0,'zero settlement');
   const standard=issue([row(2,100)],25);
   openReceivable(standard.id);
   $('paymentForm').elements.amount.value='50';
   $('paymentForm').requestSubmit();
   check(receivableRemaining(standard)===200&&JSON.parse(stored()).invoices[0].payments[0].amount===50,'payment');
   const pdf=async i=>new TextDecoder('latin1').decode(await makeInvoicePdf(i).arrayBuffer());
   const low=issue([row(2,100)],12);
   check(receivableTotal(low)===224&&(await pdf(low)).includes('Illustrativ moms 12 %'),'rate frozen');
   const i=issue([row(.5,.01),row(.5,.01,2)],25);
   const frozen=await pdf(i);
   check(invoiceNet(i)===.02&&receivableTotal(i)===.03&&frozen.includes('0,03')&&frozen.includes('0,02'),'fractional PDF');
   data.projects[0].hourlyPrice=null;
   data.articles[0].price=null;
   data.entries[0].price=999;
   const payload={format:'dolevi-demo-backup',data:structuredClone(data)};
   const prepare=async p=>prepareRestore({target:{files:[new File([JSON.stringify(p)],'backup.json')]}});
   async function reject(change){
    const p=structuredClone(payload),before=stored(),memory=JSON.stringify(data);
    change(p.data.invoices[0],p.data);
    await prepare(p);
    check(!$('restoreNow')&&$('restorePreview').textContent.includes('kunde inte godkännas')&&before===stored()&&memory===JSON.stringify(data),'restore '+change);
   }
   for(const change of [
    x=>delete x.archiveHtml,x=>x.archiveHtml=null,x=>x.archiveHtml='   ',x=>x.archiveHtml={},
    x=>x.archiveHtml='<article class="invoice-sheet">Incomplete</article>',
    x=>x.archiveHtml=x.archiveHtml.replace('invoice-totals','missing'),
    x=>delete x.archiveSnapshot.amounts,x=>delete x.calculationVersion,x=>delete x.vatRate,
    x=>delete x.archiveSnapshot,x=>delete x.archiveSnapshot.amounts.version,
    x=>delete x.archiveSnapshot.amounts.lines[0].netOre,x=>x.archiveSnapshot.entries.pop(),
    x=>x.archiveSnapshot.amounts=calculate(x.archiveSnapshot.entries,0),
    x=>x.payments=[{id:1,date:'2026-01-01',amount:.04,note:''}],
    (_,d)=>d.entries=[row(2,6000000000)],(_,d)=>d.entries=[row(1,6000000000),row(1,6000000000,2)]
   ])await reject(change);
   for(const v of [-1,.001,1e15,'1']){
    await reject((_,d)=>d.projects[0].hourlyPrice=v);
    await reject((_,d)=>d.articles[0].price=v);
   }
   await prepare(payload);
   $('restoreConfirm').checked=true;
   $('restoreConfirm').dispatchEvent(new Event('change'));
   $('restoreNow').click();
   check(data.invoices[0]!==i&&receivableTotal(data.invoices[0])===.03&&await pdf(data.invoices[0])===frozen,'frozen restore');
   const legacy=structuredClone(i);
   delete legacy.originalRequired;delete legacy.pdfArchive;delete legacy.calculationVersion;
   delete legacy.vatRate;
   delete legacy.archiveSnapshot.amounts;
   delete legacy.archiveHtml;
   check(validateBackup({...payload,data:{...payload.data,invoices:[legacy]}}).invoices.length===1,'legacy without HTML');
   check(receivableTotal(legacy)===.01,'legacy gross');
  });
  assert.deepEqual(errors,[]);
  console.log('WP-02 Chromium calculations, editors, draft membership, PDF, settlement and restore passed');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
