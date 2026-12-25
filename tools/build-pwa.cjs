const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const root=path.resolve(__dirname,'..');
const read=file=>fs.readFileSync(path.join(root,file),'utf8').replaceAll('\r\n','\n');
const out=fs.mkdtempSync(path.join(os.tmpdir(),'wp06-'));
for(const env of ['test','production']){
 const dir=path.join(out,env),scope='/dolevi-konsult/'+env+'/';
 const name=env==='test'?'TimeTracker Test':'TimeTracker';
 const production=env==='production',version=production?'1.10.1':'1.10.1-test.1';
 const icon=n=>production?'icons/clock-'+version+'-'+n+'.png':'icons/icon-'+n+'.png';
 const iconPaths=text=>text.replace(/icons\/icon-(180|192|512)\.png/g,(_,n)=>icon(n));
 fs.mkdirSync(path.join(dir,'icons'),{recursive:true});
 for(const size of [180,192,512]){
  const file=production?'icons/production/clock-'+size+'.png':icon(size);
  fs.copyFileSync(path.join(root,file),path.join(dir,icon(size)));
 }
 const write=(file,body)=>fs.writeFileSync(path.join(dir,file),body);
 const manifest={...JSON.parse(read('manifest.webmanifest')),name,short_name:name,description:name,id:scope,scope,start_url:scope+'index.html'};
 if(production)manifest.icons=manifest.icons.map(item=>({...item,src:iconPaths(item.src),purpose:'any'}));
 else manifest.background_color='#eef0f2';
 write('manifest.webmanifest',JSON.stringify(manifest,null,2));
 write('sw.js',iconPaths(read('sw.js')).replace('dolevi-shell-','timetracker-'+env+'-'));
 let html=read('index.html').replace("const profile='legacy'","const profile='"+env+"'")
  .replace('content="Dolevi"','content="'+name+'"').replace(/<title>.*?<\/title>/,'<title>'+name+'</title>')
  .replace('DOLEVI AB · DEMO',env==='test'?'TimeTracker TEST':name);
 if(env==='production'){
  // Only presentation strings differ. Keep legacy document templates intact in test.
  html=html.replace(/Exempeldata sparas[^<]+/,'Lokal lagring · Spara separat arkiv efter varje ändring.')
   .replace(/Ange endast riktiga värden[^<]+/,'Kontrollera mot registreringsbevis.')
   .replace(/i denna prototyp[^<]+/,'på denna enhet.')
   .replace(/Detta är en testprototyp[^<]+/,'Stäm av mot separat register före aktivering.')
   .replace(' (prototyp)','').replace(/Utkast och låsta testkopior[^<]+/,'Utkast och utfärdade dokument.')
   .replace(/Testversion 1\.10\.0-wp07-rc\.2[^<]+/,'Ingen automatisk säkerhetskopiering.')
   .replace(/DEMO – EJ GILTIG FAKTURA[^<]+/,'UTKAST – EJ UTFÄRDAD')
   .replace(/\* DEMO:[^<]+/,'Belopp i SEK.').replaceAll(' %*',' %')
   .replaceAll(' – TESTKOPIA','').replace(' · TESTKOPIA','').replace('Testfaktura ','Faktura ')
   .replaceAll('KREDITFAKTURA – TEST','KREDITFAKTURA').replaceAll('Endast test. ','')
   .replaceAll('TESTFAKTURA NR','FAKTURA NR').replace(/Illustrativ moms gäller[^<]+/,'Endast svenska konsulttjänster i SEK med 25 % moms kan utfärdas.')
   .replace('Inga verkliga betalningar eller fakturor hanteras.','Inga banktransaktioner utförs.')
   .replace('Testarkiverad','Utfärdad').replace('Arkivera testkredit','Utfärda kreditfaktura').replace('Arkivera låst testkredit','Utfärda kreditfaktura').replace('Lås och tilldela testnummer','Utfärda faktura')
   .replaceAll(/test(?=kredit|faktur|nummer|betalning|återbetalning|kopia|arkiv|reskontra)/g,'')
   .replaceAll('illustrativ moms','moms').replace("co.name||'Dolevi AB'","co.name||''");
 }
 if(!production)html=html.replace('</style>','@media screen{.app{background:#eef0f2}.card{background-color:white}}</style>');
 write('index.html',iconPaths(html).replaceAll('1.10.0-wp07-rc.2',version));
}
console.log(out);
