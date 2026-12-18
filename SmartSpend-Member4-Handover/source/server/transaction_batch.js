const categoryTypes = {
  food: 'expense', transport: 'expense', shopping: 'expense', bills: 'expense',
  health: 'expense', education: 'expense', entertainment: 'expense', rent: 'expense',
  salary: 'income', freelance: 'income', gift: 'income', other: 'both',
};

export const categoryNames = Object.keys(categoryTypes).join(', ');
export const maxTransactions = 10;

// Validate each proposal independently. Amounts are never added together here.
export function parseTransactionBatch(text, currentDate) {
  const cleaned = text.trim().replace(/^```(?:json)?\s*/i, '').replace(/\s*```$/, '');
  const data = JSON.parse(cleaned);
  if (data?.error === 'too_many') {
    throw Object.assign(new Error('Please enter at most 10 transactions at a time.'), { status: 422 });
  }
  if (data?.error === 'missing_amount' || !Array.isArray(data?.transactions) || !data.transactions.length) {
    throw Object.assign(new Error('No clear transaction amount was found.'), { status: 422 });
  }
  if (data.transactions.length > maxTransactions) {
    throw Object.assign(new Error('Please enter at most 10 transactions at a time.'), { status: 422 });
  }
  return data.transactions.map((item) => {
    if (!item || typeof item.amount !== 'number' || !Number.isFinite(item.amount) ||
        item.amount <= 0 || item.amount > Number.MAX_SAFE_INTEGER / 100 ||
        !['expense', 'income'].includes(item.type)) {
      throw Object.assign(new Error('A transaction has an invalid amount or type.'), { status: 422 });
    }
    const category = String(item.category || 'other').trim().toLowerCase();
    if (!Object.hasOwn(categoryTypes, category) ||
        (categoryTypes[category] !== 'both' && categoryTypes[category] !== item.type)) {
      throw Object.assign(new Error('A transaction has an invalid category.'), { status: 422 });
    }
    const date = typeof item.date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(item.date)
      ? item.date : currentDate;
    const parsed = new Date(`${date}T00:00:00Z`);
    if (!Number.isFinite(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== date) {
      throw Object.assign(new Error('A transaction has an invalid date.'), { status: 422 });
    }
    return { amount: item.amount, type: item.type, category, date,
      description: String(item.description || '').trim().slice(0, 180) };
  });
}
