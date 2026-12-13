const sharp=require('sharp');
function svg(N, opts={}){
  const c=N/2, side=N*0.62, a=-side/2, m=side*0.075, D=side-2*m, g=side*0.055;
  const S=D*0.36, L=D-S-g, x0=a+m, x1=a+m+D;
  const dark='#3E3A44', sand='#B49B7A', r=side*0.03, rr=side*0.012;
  const rect=(x,y,w,h,f)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rr}" fill="${f}"/>`;
  const bg = opts.bg ? `<rect width="${N}" height="${N}" fill="${opts.bg}"/>` : '';
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${N}" height="${N}">
  <defs><filter id="s" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="${N*0.012}" stdDeviation="${N*0.014}" flood-color="#000" flood-opacity="0.35"/></filter></defs>
  ${bg}
  <g transform="translate(${c},${c}) rotate(45)">
    <rect x="${a}" y="${a}" width="${side}" height="${side}" rx="${r}" fill="#FBFAF7" stroke="#E4DED4" stroke-width="${N*0.004}" filter="url(#s)"/>
    ${rect(x0, x0, L, S, sand)}
    ${rect(x1-S, x0, S, L, dark)}
    ${rect(x1-L, x1-S, L, S, sand)}
    ${rect(x0, x1-L, S, L, dark)}
  </g></svg>`;
}
module.exports=svg;
if(require.main===module){
  const out=process.argv[2];
  (async()=>{
    const light=await sharp(Buffer.from(svg(512))).png().toBuffer();
    // ko'rib chiqish: och va to'q fonda
    await sharp({create:{width:1060,height:530,channels:4,background:'#FFFFFF'}})
      .composite([{input:await sharp({create:{width:530,height:530,channels:4,background:'#0B1F2A'}}).png().toBuffer(),left:530,top:0},
                  {input:light,left:9,top:9},{input:light,left:539,top:9}]).png().toFile(out);
    console.log('ok');
  })();
}
