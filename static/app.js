'use strict';
const byId = id => document.getElementById(id);
const form = byId('loan-form');
const money = n => new Intl.NumberFormat('en-IN', {style:'currency',currency:'INR',maximumFractionDigits:2}).format(n);
let lastResult = null;
byId('sample').addEventListener('click', () => {
  const sample = {monthly_income:60000,monthly_expenses:20000,existing_emi:5000,loan_amount:400000,tenure_months:36,annual_rate:11};
  Object.entries(sample).forEach(([key,value]) => form.elements[key].value = value);
});
form.addEventListener('submit', async event => {
  event.preventDefault();
  byId('error').textContent = '';
  byId('submit').disabled = true;
  byId('result').hidden = true;
  byId('placeholder').hidden = false;
  lastResult = null;
  try {
    const values = Object.fromEntries([...new FormData(form)].map(([key,value]) => [key,Number(value)]));
    const response = await fetch('/api/predict',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(values)});
    if (!response.ok) throw new Error('Please check the input values and try again.');
    const result = await response.json();
    lastResult = result;
    byId('score').textContent = result.demo_score + '%';
    byId('score-bar').value = result.demo_score;
    byId('label').textContent = result.demo_label;
    for (const [id,key] of Object.entries({emi:'monthly_emi',remaining:'remaining_monthly',interest:'total_interest',repayment:'total_repayment'})) byId(id).textContent = money(result[key]);
    byId('ratio').textContent = `Debt payments / monthly income: ${result.debt_ratio}%. ${result.notice}`;
    byId('placeholder').hidden = true;
    byId('result').hidden = false;
  } catch (error) { byId('error').textContent = error.message; }
  finally { byId('submit').disabled = false; }
});
byId('export').addEventListener('click', () => {
  if (!lastResult) return;
  const quote = x => '"' + String(x).replaceAll('"','""') + '"';
  const csv = 'metric,value\r\n' + Object.entries(lastResult).map(pair => pair.map(quote).join(',')).join('\r\n');
  const url = URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
  const link = document.createElement('a'); link.href=url; link.download='smartloan-demo-result.csv'; link.click(); setTimeout(()=>URL.revokeObjectURL(url),1000);
});
async function loadMetrics() {
  try {
    const response = await fetch('/api/metrics'); if (!response.ok) throw new Error();
    const data = await response.json(); const root=byId('metrics'); root.replaceChildren();
    const summary=document.createElement('p'); summary.textContent=`${data.records} fictional records · ${data.train_records} training · ${data.test_records} testing · Active: ${data.active_model}`; root.append(summary);
    const grid=document.createElement('div'); grid.className='metrics-grid';
    for(const m of data.metrics){const card=document.createElement('div');card.className='metric';const name=document.createElement('b');name.textContent=m.model;const accuracy=document.createElement('strong');accuracy.textContent=(m.accuracy*100).toFixed(1)+'% accuracy';const detail=document.createElement('span');detail.textContent=`F1: ${m.f1.toFixed(3)} · Balanced accuracy: ${(m.balanced_accuracy*100).toFixed(1)}%`;card.append(name,accuracy,detail);grid.append(card);} root.append(grid);
  }catch {byId('metrics').textContent='Model evaluation unavailable. Reload the page to retry.';}
}
loadMetrics();
