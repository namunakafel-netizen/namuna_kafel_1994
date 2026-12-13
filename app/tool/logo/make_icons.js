const sharp=require('sharp');const fs=require('fs');const path=require('path');
const svg=require('./pinwheel.js');const app=process.argv[2];
const png=(n,o)=>sharp(Buffer.from(svg(n,o))).png().toBuffer();
(async()=>{
 fs.writeFileSync(path.join(app,'assets','app_icon.png'),await png(512));
 const sizes=[16,24,32,48,64,128,256];
 const pngs=await Promise.all(sizes.map(s=>png(s)));
 const head=Buffer.alloc(6);head.writeUInt16LE(1,2);head.writeUInt16LE(sizes.length,4);
 let off=6+16*sizes.length;const dir=[];
 sizes.forEach((s,i)=>{const e=Buffer.alloc(16);e[0]=s>=256?0:s;e[1]=s>=256?0:s;e.writeUInt16LE(1,4);e.writeUInt16LE(32,6);e.writeUInt32LE(pngs[i].length,8);e.writeUInt32LE(off,12);off+=pngs[i].length;dir.push(e);});
 fs.writeFileSync(path.join(app,'windows','runner','resources','app_icon.ico'),Buffer.concat([head,...dir,...pngs]));
 for(const [d,s] of Object.entries({mdpi:48,hdpi:72,xhdpi:96,xxhdpi:144,xxxhdpi:192})){
  const dp=path.join(app,'android','app','src','main','res','mipmap-'+d);
  fs.writeFileSync(path.join(dp,'ic_launcher.png'),await png(s,{bg:'#F4F1EC'}));
  const r=s/2;const mask=Buffer.from(`<svg width="${s}" height="${s}"><circle cx="${r}" cy="${r}" r="${r}"/></svg>`);
  await sharp(await png(s,{bg:'#F4F1EC'})).composite([{input:mask,blend:'dest-in'}]).png().toFile(path.join(dp,'ic_launcher_round.png'));
 }
 const w=path.join(app,'web');
 fs.writeFileSync(path.join(w,'favicon.png'),await png(32));
 for(const s of [192,512]){
  fs.writeFileSync(path.join(w,'icons',`Icon-${s}.png`),await png(s));
  fs.writeFileSync(path.join(w,'icons',`Icon-maskable-${s}.png`),await png(s,{bg:'#F4F1EC'}));
 }
 console.log('ok');
})();
