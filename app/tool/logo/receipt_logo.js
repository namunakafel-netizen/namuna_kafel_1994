// Namuna Kafel chek logosi: oltin logodagi olmosning oq-qora (termal printer) varianti.
const sharp=require('sharp');
function svg(bgWhite){
  const N=480, c=N/2, side=318, a=-side/2;
  const gap=9, m=22;            // ramka ichki chegarasi
  const ia=a+m, D=side-2*m, g=13, S=D*0.36, L=D-S-g, x0=ia, x1=ia+D;
  const hatch=`<pattern id="h" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="7" height="7" fill="#fff"/><rect width="3" height="7" fill="#000"/></pattern>`;
  const veins=`<path d="M${x0+10},${x0+S*0.75} C${x0+L*0.3},${x0+S*0.35} ${x0+L*0.55},${x0+S*0.9} ${x0+L-8},${x0+S*0.25}" stroke="#000" stroke-width="2.2" fill="none"/>
    <path d="M${x0+L*0.25},${x0+6} C${x0+L*0.35},${x0+S*0.45} ${x0+L*0.2},${x0+S*0.7} ${x0+L*0.42},${x0+S-6}" stroke="#000" stroke-width="1.6" fill="none"/>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${N}" height="${N}">
  <defs>${hatch}</defs>
  ${bgWhite?`<rect width="${N}" height="${N}" fill="#fff"/>`:''}
  <g transform="translate(${c},${c}) rotate(45)">
    <rect x="${a}" y="${a}" width="${side}" height="${side}" fill="#fff" stroke="#000" stroke-width="10"/>
    <rect x="${a+gap}" y="${a+gap}" width="${side-2*gap}" height="${side-2*gap}" fill="#000"/>
    <rect x="${ia-3}" y="${ia-3}" width="${D+6}" height="${D+6}" fill="#fff"/>
    <rect x="${x0}" y="${x0}" width="${L}" height="${S}" fill="#000"/>
    <rect x="${x1-S}" y="${x0}" width="${S}" height="${L}" fill="url(#h)" stroke="#000" stroke-width="3"/>
    <rect x="${x1-L}" y="${x1-S}" width="${L}" height="${S}" fill="#000"/>
    <rect x="${x0}" y="${x1-L}" width="${S}" height="${L}" fill="#fff" stroke="#000" stroke-width="3"/>
    <path d="M${x0+S*0.2},${x1-L+8} C${x0+S*0.7},${x1-L*0.7} ${x0+S*0.15},${x1-L*0.45} ${x0+S*0.75},${x1-10}" stroke="#000" stroke-width="2.2" fill="none"/>
    <path d="M${x0+6},${x1-L*0.55} C${x0+S*0.4},${x1-L*0.5} ${x0+S*0.55},${x1-L*0.3} ${x0+S-6},${x1-L*0.25}" stroke="#000" stroke-width="1.6" fill="none"/>
    <rect x="${x0+S+g}" y="${x0+S+g}" width="${D-2*S-2*g}" height="${D-2*S-2*g}" fill="#000"/>
  </g>
  <text x="${c}" y="${c+62}" text-anchor="middle" font-family="Times New Roman, Georgia, serif" font-weight="700" font-size="190"
        fill="#000" stroke="#fff" stroke-width="14" stroke-linejoin="round" paint-order="stroke">N</text>
  </svg>`;
}
module.exports=svg;
if(require.main===module){
  const out=process.argv[2];
  sharp(Buffer.from(svg(true))).png().toFile(out).then(()=>console.log('ok'));
}
