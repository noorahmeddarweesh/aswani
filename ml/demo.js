// Reproduce the exported scikit-learn char_wb vectorizer and linear decision scores.
function predict(name, model) {
  const tokens = name.toLowerCase().normalize('NFKD').replace(/\p{Mn}/gu,'').trim().split(/\s+/u);
  const counts = new Map();
  for (const token of tokens) {
    if (!token) continue;
    const chars = Array.from(' ' + token + ' ');
    for (let n=2; n<=5; n++) {
      for (let start=0; start+n<=chars.length; start++) {
        const gram = chars.slice(start,start+n).join('');
        if (!Object.hasOwn(model.vocab,gram)) continue;
        const j = model.vocab[gram];
        counts.set(j,(counts.get(j)||0)+1);
      }
      if (n>=chars.length) break;
    }
  }
  const values = Array.from(counts, ([j,count]) => [j,(1+Math.log(count))*model.idf[j]]);
  const norm = Math.sqrt(values.reduce((s,[,v])=>s+v*v,0)) || 1;
  const scores = model.classes.map((label,i)=>({label, score: values.reduce(
    (s,[j,v])=>s+model.weights[i][j]*v/norm, model.intercept[i])}));
  return {scores:scores.sort((a,b)=>b.score-a.score), features:counts.size};
}
if (typeof module !== 'undefined') module.exports = predict;
