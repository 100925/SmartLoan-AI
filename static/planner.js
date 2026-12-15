(() => {
  'use strict';
  const get = id => document.getElementById(id);
  const loan = get('loan-form');
  const extras = get('extras');
  const output = get('plan-output');
  const status = get('plan-status');
  const mode = get('plan-mode');
  const columns = ['month', 'opening', 'payment', 'principal', 'interest', 'extra', 'balance'];
  const currency = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR' });
  const money = amount => currency.format(amount / 100);
  let comparison;
  let version = 0;

  function invalidate() {
    version++;
    comparison = null;
    output.hidden = true;
    status.textContent = '';
  }

  function render() {
    if (!comparison) return;
    const plan = comparison[mode.value];
    get('plan-summary').textContent =
      plan.months + ' months · Interest ' + money(plan.interest) +
      ' · Total paid ' + money(plan.repaid) + ' · Extra applied ' + money(plan.extra);
    const fragment = document.createDocumentFragment();
    for (const row of plan.rows) {
      const tr = document.createElement('tr');
      for (const key of columns) {
        const cell = tr.insertCell();
        cell.textContent = key === 'month' ? row.month : money(row[key]);
      }
      fragment.append(tr);
    }
    get('plan-rows').replaceChildren(fragment);
    output.hidden = false;
  }

  extras.addEventListener('submit', async event => {
    event.preventDefault();
    invalidate();
    const current = version;
    const payload = {};
    for (const name of ['loan_amount', 'annual_rate', 'tenure_months']) {
      const input = loan.elements.namedItem(name);
      if (!input.reportValidity()) return;
      payload[name] = input.valueAsNumber;
    }
    for (const [key, value] of new FormData(extras)) {
      payload[key] = Number(value);
    }
    if (payload.lump_sum && payload.lump_month > payload.tenure_months) {
      status.textContent = 'Choose a payment month within the loan term.';
      return;
    }
    status.textContent = 'Calculating schedules…';
    try {
      const response = await fetch('/api/repayment', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
      });
      if (!response.ok) throw new Error('Schedule unavailable');
      const data = await response.json();
      if (current !== version) return;
      comparison = data;
      mode.value = 'revised';
      status.textContent = 'With extra payments you save ' + money(data.interest_saved) +
        ' in simulated interest and finish ' + data.months_saved + ' months earlier.';
      render();
    } catch {
      if (current === version) {
        status.textContent = 'Could not load schedules. Check the inputs and server, then try again.';
      }
    }
  });

  get('save-plan').addEventListener('click', () => {
    if (!comparison) return;
    const lines = [columns.map(key => key === 'month' ? key : key + '_INR').join(',')];
    for (const row of comparison[mode.value].rows) {
      lines.push(columns.map(key =>
        key === 'month' ? row.month : (row[key] / 100).toFixed(2)
      ).join(','));
    }
    const blob = new Blob([lines.join('\r\n')], { type: 'text/csv;charset=utf-8' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = 'smartloan-' + mode.value + '.csv';
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 1000);
  });

  mode.addEventListener('change', render);
  extras.addEventListener('input', invalidate);
  loan.addEventListener('input', invalidate);
  loan.addEventListener('reset', invalidate);
  loan.addEventListener('click', event => {
    if (event.target.closest('button[type="button"]')) invalidate();
  });
})();
