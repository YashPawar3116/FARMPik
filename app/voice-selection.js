// Browser APIs do not expose a standard voice-gender property.
// Accept explicitly female-labelled voices and a small set of known female names.
// Never silently use a mismatched language or an unknown/default male voice.
export function chooseFemaleVoice(voices, lang){
  const want=lang==='mr'?'mr':'en';
  const candidates=Array.from(voices||[]).filter(v=>{
    const name=String(v.name||'').toLowerCase();
    return String(v.lang||'').toLowerCase().split(/[-_]/)[0]===want &&
      /\bfemale\b|\bwoman\b|\b(aarohi|neerja|heera|samantha|zira|susan|serena|karen|veena|raveena)\b/.test(name);
  });
  return candidates.sort((a,b)=>Number(String(b.lang).toLowerCase().replace('_','-')===want+'-in')-Number(String(a.lang).toLowerCase().replace('_','-')===want+'-in') || Number(!!b.localService)-Number(!!a.localService))[0]||null;
}
