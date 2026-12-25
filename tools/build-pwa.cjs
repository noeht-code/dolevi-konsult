const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const root=path.resolve(__dirname,'..');
const read=file=>fs.readFileSync(path.join(root,file),'utf8').replaceAll('\r\n','\n');
const out=fs.mkdtempSync(path.join(os.tmpdir(),'wp06-'));
for(const env of ['test','production']){
 const dir=path.join(out,env),scope='/dolevi-konsult/'+env+'/';
 const name=env==='test'?'TimeTracker Test':'TimeTracker';
 fs.mkdirSync(path.join(dir,'icons'),{recursive:true});
 for(const size of [180,192,512]){
  const file='icons/icon-'+size+'.png';
  fs.copyFileSync(path.join(root,file),path.join(dir,file));
 }
 const write=(file,body)=>fs.writeFileSync(path.join(dir,file),body);
 const manifest={...JSON.parse(read('manifest.webmanifest')),name,short_name:name,description:name,id:scope,scope,start_url:scope+'index.html'};
 write('manifest.webmanifest',JSON.stringify(manifest,null,2));
 write('sw.js',read('sw.js').replace('dolevi-shell-','timetracker-'+env+'-'));
 let html=read('index.html').replace("const profile='legacy'","const profile='"+env+"'")
  .replace('content="Dolevi"','content="'+name+'"').replace(/<title>.*?<\/title>/,'<title>'+name+'</title>')
  .replace('DOLEVI AB · DEMO',name).replaceAll('1.10.0-wp06-rc.1','WP06 RC1');
 if(env==='production'){
  // Only presentation strings differ. Keep legacy document templates intact in test.
  html=html.replace(/Exempeldata sparas[^<]+/,'Lokal lagring · Spara separat arkiv efter varje ändring.')
   .replace(/Ange endast riktiga värden[^<]+/,'Kontrollera mot registreringsbevis.')
   .replace(/i denna prototyp[^<]+/,'på denna enhet.')
   .replace(/Detta är en testprototyp[^<]+/,'Stäm av mot separat register före aktivering.')
   .replace(' (prototyp)','').replace(/Utkast och låsta testkopior[^<]+/,'Utkast och utfärdade dokument.')
   .replace(/Testversion WP06 RC1[^<]+/,'Ingen automatisk säkerhetskopiering.')
   .replace(/DEMO – EJ GILTIG FAKTURA[^<]+/,'UTKAST – EJ UTFÄRDAD')
   .replace(/\* DEMO:[^<]+/,'Belopp i SEK.').replaceAll(' %*',' %')
   .replace('TESTKOPIA – EJ GILTIG FAKTURA','Arkivkopia')
   .replace('TESTKOPIA – EJ UTFÄRDAD','UTFÄRDAD').replaceAll(' – TESTKOPIA','').replace(' · TESTKOPIA','').replace('Testfaktura ','Faktura ')
   .replace("'Arkiverat testunderlag. Ingen giltig faktura har utfärdats.'","'Bilaga till faktura '+raw")
   .replace('* Illustrativ moms. Testkopia – ej giltig faktura.','Belopp i SEK.')
   .replaceAll('KREDITFAKTURA – TEST','KREDITFAKTURA').replaceAll('Endast test. ','')
   .replaceAll('TESTFAKTURA NR','FAKTURA NR').replace(/Illustrativ moms gäller[^<]+/,'Endast svenska konsulttjänster i SEK med 25 % moms kan utfärdas.')
   .replace('Inga verkliga betalningar eller fakturor hanteras.','Inga banktransaktioner utförs.')
   .replace('Testarkiverad','Utfärdad').replace('Testkopia ','Faktura ').replace('Lås och tilldela testnummer','Utfärda faktura')
   .replaceAll(/test(?=kredit|faktur|nummer|betalning|återbetalning|kopia|arkiv|reskontra)/g,'')
   .replaceAll('illustrativ moms','moms').replace("co.name||'Dolevi AB'","co.name||''");
 }
 write('index.html',html);
}
console.log(out);
