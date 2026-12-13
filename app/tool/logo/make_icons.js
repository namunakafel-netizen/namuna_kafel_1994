// Namuna Kafel belgisi: logodagi oltin "N" li olmos, foni kesilgan (shaffof rombik).
const sharp=require('sharp');const fs=require('fs');const path=require('path');
const [src,app]=process.argv.slice(2);
(async()=>{
 const crop=await sharp(src).extract({left:252,top:128,width:800,height:800}).png().toBuffer();
 const mask=Buffer.from('<svg width="800" height="800"><polygon points="400,18 782,400 400,782 18,400" fill="#fff"/></svg>');
 const emb=await sharp(crop).composite([{input:mask,blend:'dest-in'}]).resize(1024,1024).png().toBuffer();
 const png=(s)=>sharp(emb).resize(s,s).png({compressionLevel:9}).toBuffer();
 fs.writeFileSync(path.join(app,'assets','app_icon.png'),await png(512));
 const sizes=[16,24,32,48,64,128,256];
 const pngs=await Promise.all(sizes.map(png));
 const head=Buffer.alloc(6);head.writeUInt16LE(1,2);head.writeUInt16LE(sizes.length,4);
 let off=6+16*sizes.length;const dir=[];
 sizes.forEach((s,i)=>{const e=Buffer.alloc(16);e[0]=s>=256?0:s;e[1]=s>=256?0:s;e.writeUInt16LE(1,4);e.writeUInt16LE(32,6);e.writeUInt32LE(pngs[i].length,8);e.writeUInt32LE(off,12);off+=pngs[i].length;dir.push(e);});
 fs.writeFileSync(path.join(app,'windows','runner','resources','app_icon.ico'),Buffer.concat([head,...dir,...pngs]));
 for(const [d,s] of Object.entries({mdpi:48,hdpi:72,xhdpi:96,xxhdpi:144,xxxhdpi:192})){
  const dp=path.join(app,'android','app','src','main','res','mipmap-'+d);
  fs.writeFileSync(path.join(dp,'ic_launcher.png'),await png(s));
  fs.writeFileSync(path.join(dp,'ic_launcher_round.png'),await png(s));
 }
 const w=path.join(app,'web');
 fs.writeFileSync(path.join(w,'favicon.png'),await png(32));
 for(const s of [192,512]){
  fs.writeFileSync(path.join(w,'icons',`Icon-${s}.png`),await png(s));
  const inner=Math.round(s*0.8);const ic=await sharp(emb).resize(inner,inner).png().toBuffer();
  await sharp({create:{width:s,height:s,channels:4,background:'#FFFFFF'}}).composite([{input:ic,gravity:'center'}]).png().toFile(path.join(w,'icons',`Icon-maskable-${s}.png`));
 }
 console.log('ok');
})();
