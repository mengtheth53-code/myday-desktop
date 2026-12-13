const STORAGE_KEY = 'myday_aba_job_leads_v1';

export const CLIENT_TYPES = ['New Lead', 'Existing ABA Client'];
export const BUSINESS_TYPES = [
  'Retail/Shop',
  'Service',
  'Workshop/Craft',
  'Food/Cafe',
  'Other',
];
export const CURRENCIES = ['USD', 'KHR'];
export const LOAN_PURPOSES = ['Working Capital', 'CAPEX', 'Expansion', 'Mixed'];
export const PIPELINE_STAGES = [
  'New Lead',
  'Site Visit Scheduled',
  'Docs & CBC Check',
  'Credit Review',
  'Collateral & Disbursement',
  'Active & Monitoring',
  'Closed - Won',
  'Closed - Lost',
];
export const LEGAL_DOC_STATUSES = [
  'Patent/License Available',
  'Informal/Local Only',
  'Pending',
];
export const CBC_STATUSES = [
  'Not Checked',
  'Clean',
  'Minor Delay',
  'Issue',
  'Needs Review',
];
export const COLLATERAL_TYPES = [
  'Hard Title',
  'Soft Title',
  'Shop/Stall Cert',
  'Deposit/Guarantee',
  'None/Other',
];
export const LAND_OFFICE_STATUSES = ['Not Started', 'In Process', 'Completed'];
export const REPAYMENT_HEALTH_OPTIONS = [
  'On Time',
  'Watchlist',
  'Delinquent - Follow Up',
];

export function calculateNetCashFlow(revenue, expense, existingDebt) {
  return (Number(revenue) || 0) - (Number(expense) || 0) - (Number(existingDebt) || 0);
}

export function estimateMonthlyInstallment(amount, tenorMonths, monthlyRatePct = 0.9) {
  const amt = Number(amount) || 0;
  const tenor = Number(tenorMonths) || 0;
  if (amt <= 0 || tenor <= 0) return 0;
  return Math.round(amt / tenor + amt * (monthlyRatePct / 100));
}

export const jobLeadService = {
  getAll() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      const parsed = raw ? JSON.parse(raw) : [];
      return Array.isArray(parsed) ? parsed : [];
    } catch {
      return [];
    }
  },

  saveAll(leads) {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(leads));
    return leads;
  },

  generateNextLeadCode(leads = []) {
    let maxNum = 0;
    for (const l of leads) {
      const match = String(l.lead_code || '').match(/SBL-(\d+)/i);
      if (match) {
        const val = parseInt(match[1], 10);
        if (val > maxNum) maxNum = val;
      }
    }
    return `SBL-${String(maxNum + 1).padStart(3, '0')}`;
  },

  create(payload) {
    const existing = this.getAll();
    const leadCode = payload.lead_code?.trim() || this.generateNextLeadCode(existing);
    const netCashFlow = calculateNetCashFlow(
      payload.monthly_revenue,
      payload.monthly_operating_expense,
      payload.existing_debt_monthly
    );
    const record = {
      ...payload,
      id: `lead-${Date.now()}`,
      lead_code: leadCode,
      net_cash_flow: netCashFlow,
      created_at: new Date().toISOString(),
      updated_at: new Date().toISOString(),
    };
    const next = [record, ...existing];
    this.saveAll(next);
    return record;
  },

  update(id, payload) {
    const existing = this.getAll();
    const netCashFlow = calculateNetCashFlow(
      payload.monthly_revenue,
      payload.monthly_operating_expense,
      payload.existing_debt_monthly
    );
    let updatedRecord = null;
    const next = existing.map((item) => {
      if (item.id === id) {
        updatedRecord = {
          ...item,
          ...payload,
          net_cash_flow: netCashFlow,
          updated_at: new Date().toISOString(),
        };
        return updatedRecord;
      }
      return item;
    });
    this.saveAll(next);
    return updatedRecord;
  },

  delete(id) {
    const existing = this.getAll();
    const next = existing.filter((item) => item.id !== id);
    this.saveAll(next);
    return next;
  },

  createSampleLead() {
    const today = new Date().toISOString().split('T')[0];
    return this.create({
      client_name: 'Sokha Chan',
      phone_number: '012 889 456',
      client_type: 'Existing ABA Client',
      business_name: 'Sokha Mini Mart & Wholesale',
      business_type: 'Retail/Shop',
      location_area: 'Sangkat Boeung Kak 1, Khan Toul Kork, Phnom Penh',
      requested_amount: 25000,
      requested_currency: 'USD',
      loan_purpose: 'Working Capital',
      pipeline_stage: 'Site Visit Scheduled',
      next_follow_up_date: today,
      quick_note: 'Needs stock expansion before peak season. Verify shop patent & stock turnover.',
      business_years: '4 years',
      legal_doc_status: 'Patent/License Available',
      monthly_revenue: 14500,
      monthly_operating_expense: 10200,
      existing_debt_monthly: 450,
      cbc_status: 'Clean',
      proposed_tenor_months: 36,
      estimated_installment: 890,
      collateral_type: 'Hard Title',
      collateral_owner: 'Sokha Chan & Spouse',
      collateral_location: 'Khan Sen Sok, Phnom Penh',
      estimated_collateral_value: 65000,
      site_visit_date: today,
      site_visit_findings: 'Busy corner shop, high daily foot traffic, ~$18k inventory on shelves.',
      land_office_status: 'Not Started',
      disbursement_date: '',
      repayment_health: 'On Time',
    });
  },
};
