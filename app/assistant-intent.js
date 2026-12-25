// Deterministic action detection; advice about selling is not an instruction to create a lot.
export function isLotIntent(text) {
  const t=String(text).trim().toLowerCase().replace(/[०-९]/g,c=>'०१२३४५६७८९'.indexOf(c));
  if (/where.*sell|when.*sell|how.*sell|should.*sell|best.*sell|कुठे.*विक|कोठे.*विक|कधी.*विक|कसा.*विक|कशी.*विक|भाव/.test(t) && !/create.*lot|लॉट तयार/.test(t)) return false;
  return /\b(create|add|make|register|post|start)\b.*\blot\b|\bnew lot\b|\bi (want|need|would like) to sell\b|^sell\s+|\blist my (crop|produce)\b|लॉट\s*(तयार|नोंद|बनव)|नवीन लॉट|विकायच|विक्री कराय|माल विकायला/.test(t);
}
