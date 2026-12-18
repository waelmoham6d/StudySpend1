import test from 'node:test';
import assert from 'node:assert/strict';
import { parseTransactionBatch } from '../transaction_batch.js';

const today = '2026-12-16';
const fuel = { amount: 150, type: 'expense', category: 'transport', date: today, description: 'بنزين' };
const medicine = { amount: 200, type: 'expense', category: 'health', date: today, description: 'علاج' };
const parse = (transactions) => parseTransactionBatch(JSON.stringify({ transactions }), today);

test('keeps distinct transactions and their amounts in order', () => {
  assert.deepEqual(parse([fuel, medicine]), [fuel, medicine]);
});

test('normalizes category and supplies a missing date', () => {
  const [row] = parse([{ ...fuel, category: ' TRANSPORT ', date: undefined }]);
  assert.equal(row.category, 'transport');
  assert.equal(row.date, today);
});

test('rejects incomplete or incompatible entries without dropping them', () => {
  for (const invalid of [
    { ...medicine, amount: 0 }, { ...medicine, amount: '200' },
    { ...medicine, category: 'salary' }, { ...medicine, date: '2026-02-30' },
    { ...medicine, type: 'unknown' }, null,
  ]) assert.throws(() => parse([fuel, invalid]), { status: 422 });
});

test('rejects missing amounts and oversized batches', () => {
  assert.throws(() => parseTransactionBatch('{"error":"missing_amount"}', today), { status: 422 });
  assert.throws(() => parseTransactionBatch('{"error":"too_many"}', today), { status: 422 });
  assert.throws(() => parse(Array(11).fill(fuel)), { status: 422 });
});
