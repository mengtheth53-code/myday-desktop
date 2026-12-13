import React, { useState, useEffect } from 'react';
import {
  X,
  Briefcase,
  Calculator,
  Home,
  Save,
  Trash2,
  TrendingUp,
  AlertTriangle,
} from 'lucide-react';
import {
  CLIENT_TYPES,
  BUSINESS_TYPES,
  CURRENCIES,
  LOAN_PURPOSES,
  PIPELINE_STAGES,
  LEGAL_DOC_STATUSES,
  CBC_STATUSES,
  COLLATERAL_TYPES,
  LAND_OFFICE_STATUSES,
  REPAYMENT_HEALTH_OPTIONS,
  calculateNetCashFlow,
  estimateMonthlyInstallment,
} from '../../services/jobLeadService';

export function JobLeadModal({
  isOpen,
  initialLead,
  suggestedLeadCode,
  onClose,
  onSave,
  onDelete,
}) {
  const [activeSection, setActiveSection] = useState('core');
  const [form, setForm] = useState({});

  useEffect(() => {
    if (!isOpen) return;
    const today = new Date().toISOString().split('T')[0];
    setActiveSection('core');
    setForm({
      lead_code: initialLead?.lead_code || suggestedLeadCode || 'SBL-001',
      client_name: initialLead?.client_name || '',
      phone_number: initialLead?.phone_number || '',
      client_type: initialLead?.client_type || CLIENT_TYPES[0],
      business_name: initialLead?.business_name || '',
      business_type: initialLead?.business_type || BUSINESS_TYPES[0],
      location_area: initialLead?.location_area || '',
      requested_amount: initialLead?.requested_amount ?? '',
      requested_currency: initialLead?.requested_currency || 'USD',
      loan_purpose: initialLead?.loan_purpose || LOAN_PURPOSES[0],
      pipeline_stage: initialLead?.pipeline_stage || PIPELINE_STAGES[0],
      next_follow_up_date: initialLead?.next_follow_up_date ?? today,
      quick_note: initialLead?.quick_note || '',
      // Section 2
      business_years: initialLead?.business_years || '',
      legal_doc_status: initialLead?.legal_doc_status || LEGAL_DOC_STATUSES[0],
      monthly_revenue: initialLead?.monthly_revenue ?? '',
      monthly_operating_expense: initialLead?.monthly_operating_expense ?? '',
      existing_debt_monthly: initialLead?.existing_debt_monthly ?? '',
      cbc_status: initialLead?.cbc_status || CBC_STATUSES[0],
      proposed_tenor_months: initialLead?.proposed_tenor_months ?? 24,
      estimated_installment: initialLead?.estimated_installment ?? '',
      // Section 3
      collateral_type: initialLead?.collateral_type || COLLATERAL_TYPES[0],
      collateral_owner: initialLead?.collateral_owner || '',
      collateral_location: initialLead?.collateral_location || '',
      estimated_collateral_value: initialLead?.estimated_collateral_value ?? '',
      site_visit_date: initialLead?.site_visit_date || '',
      site_visit_findings: initialLead?.site_visit_findings || '',
      land_office_status: initialLead?.land_office_status || LAND_OFFICE_STATUSES[0],
      disbursement_date: initialLead?.disbursement_date || '',
      repayment_health: initialLead?.repayment_health || REPAYMENT_HEALTH_OPTIONS[0],
    });
  }, [isOpen, initialLead, suggestedLeadCode]);

  if (!isOpen) return null;

  const updateField = (key, val) => setForm((prev) => ({ ...prev, [key]: val }));

  const netCashFlow = calculateNetCashFlow(
    form.monthly_revenue,
    form.monthly_operating_expense,
    form.existing_debt_monthly
  );
  const installment = Number(form.estimated_installment) || 0;
  const dscr = installment > 0 ? netCashFlow / installment : 0;
  const reqAmount = Number(form.requested_amount) || 0;
  const colValue = Number(form.estimated_collateral_value) || 0;
  const ltv = reqAmount > 0 && colValue > 0 ? (reqAmount / colValue) * 100 : 0;

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!form.client_name?.trim() || !form.phone_number?.trim() || !form.business_name?.trim()) {
      setActiveSection('core');
      return;
    }
    onSave({
      ...form,
      requested_amount: Number(form.requested_amount) || 0,
      monthly_revenue: Number(form.monthly_revenue) || 0,
      monthly_operating_expense: Number(form.monthly_operating_expense) || 0,
      existing_debt_monthly: Number(form.existing_debt_monthly) || 0,
      proposed_tenor_months: Number(form.proposed_tenor_months) || 24,
      estimated_installment: Number(form.estimated_installment) || 0,
      estimated_collateral_value: Number(form.estimated_collateral_value) || 0,
    });
    onClose();
  };

  const tabs = [
    { id: 'core', label: '1. Core & Pipeline', icon: Briefcase },
    { id: 'financial', label: '2. Financial & CBC', icon: Calculator },
    { id: 'collateral', label: '3. Collateral & Visit', icon: Home },
  ];

  const inputCls =
    'w-full px-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500';
  const labelCls = 'block text-xs font-bold text-slate-600 mb-1';

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 backdrop-blur-xs p-4">
      <div className="bg-white rounded-2xl border border-slate-200 shadow-2xl w-full max-w-3xl max-h-[90vh] flex flex-col overflow-hidden">
        {/* Header */}
        <div className="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
          <div>
            <h3 className="text-lg font-bold text-slate-900">
              {initialLead ? `Edit Lead • ${form.lead_code}` : `New ABA SBL Lead (${form.lead_code})`}
            </h3>
            <p className="text-xs text-slate-500">
              Fill Section 1 first; update Financial, CBC & Collateral as the loan progresses.
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="p-2 text-slate-400 hover:text-slate-600 rounded-lg hover:bg-slate-100"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Section Tabs */}
        <div className="px-6 pt-2 bg-slate-50 border-b border-slate-200 flex gap-2 overflow-x-auto">
          {tabs.map((tab) => {
            const Icon = tab.icon;
            const active = activeSection === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => setActiveSection(tab.id)}
                className={`flex items-center gap-2 px-4 py-2.5 text-xs font-bold border-b-2 transition-colors whitespace-nowrap ${
                  active
                    ? 'border-indigo-600 text-indigo-700 bg-white rounded-t-xl'
                    : 'border-transparent text-slate-500 hover:text-slate-800'
                }`}
              >
                <Icon className="w-4 h-4" />
                {tab.label}
              </button>
            );
          })}
        </div>

        {/* Form Body + Pinned Footer */}
        <form onSubmit={handleSubmit} className="flex-1 flex flex-col min-h-0">
          <div className="flex-1 overflow-y-auto p-6 space-y-4">
          {activeSection === 'core' && (
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className={labelCls}>Lead Code *</label>
                <input
                  required
                  value={form.lead_code || ''}
                  onChange={(e) => updateField('lead_code', e.target.value)}
                  placeholder="SBL-001"
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Client Type</label>
                <select
                  value={form.client_type || CLIENT_TYPES[0]}
                  onChange={(e) => updateField('client_type', e.target.value)}
                  className={inputCls}
                >
                  {CLIENT_TYPES.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className={labelCls}>Client Name / Owner *</label>
                <input
                  required
                  value={form.client_name || ''}
                  onChange={(e) => updateField('client_name', e.target.value)}
                  placeholder="e.g. Sokha Chan"
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Phone Number *</label>
                <input
                  required
                  value={form.phone_number || ''}
                  onChange={(e) => updateField('phone_number', e.target.value)}
                  placeholder="012 889 456"
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Business / Shop Name *</label>
                <input
                  required
                  value={form.business_name || ''}
                  onChange={(e) => updateField('business_name', e.target.value)}
                  placeholder="e.g. Sokha Mini Mart"
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Business Type</label>
                <select
                  value={form.business_type || BUSINESS_TYPES[0]}
                  onChange={(e) => updateField('business_type', e.target.value)}
                  className={inputCls}
                >
                  {BUSINESS_TYPES.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
              <div className="sm:col-span-2">
                <label className={labelCls}>Location Area (Sangkat / Khan / Province)</label>
                <input
                  value={form.location_area || ''}
                  onChange={(e) => updateField('location_area', e.target.value)}
                  placeholder="Sangkat Boeung Kak 1, Toul Kork, Phnom Penh"
                  className={inputCls}
                />
              </div>
              <div className="flex gap-2">
                <div className="flex-1">
                  <label className={labelCls}>Requested Amount</label>
                  <input
                    type="number"
                    min="0"
                    step="any"
                    value={form.requested_amount ?? ''}
                    onChange={(e) => updateField('requested_amount', e.target.value)}
                    placeholder="25000"
                    className={inputCls}
                  />
                </div>
                <div className="w-24">
                  <label className={labelCls}>Currency</label>
                  <select
                    value={form.requested_currency || 'USD'}
                    onChange={(e) => updateField('requested_currency', e.target.value)}
                    className={inputCls}
                  >
                    {CURRENCIES.map((c) => (
                      <option key={c} value={c}>{c}</option>
                    ))}
                  </select>
                </div>
              </div>
              <div>
                <label className={labelCls}>Loan Purpose</label>
                <select
                  value={form.loan_purpose || LOAN_PURPOSES[0]}
                  onChange={(e) => updateField('loan_purpose', e.target.value)}
                  className={inputCls}
                >
                  {LOAN_PURPOSES.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className={labelCls}>Pipeline Stage</label>
                <select
                  value={form.pipeline_stage || PIPELINE_STAGES[0]}
                  onChange={(e) => updateField('pipeline_stage', e.target.value)}
                  className={inputCls}
                >
                  {PIPELINE_STAGES.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className={labelCls}>Next Follow-up / Site Visit Date</label>
                <input
                  type="date"
                  value={form.next_follow_up_date || ''}
                  onChange={(e) => updateField('next_follow_up_date', e.target.value)}
                  className={inputCls}
                />
              </div>
              <div className="sm:col-span-2">
                <label className={labelCls}>Quick Note</label>
                <textarea
                  rows={2}
                  value={form.quick_note || ''}
                  onChange={(e) => updateField('quick_note', e.target.value)}
                  placeholder="Initial notes, urgent follow-up items..."
                  className={inputCls}
                />
              </div>
            </div>
          )}

          {activeSection === 'financial' && (
            <div className="space-y-4">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <div>
                  <label className={labelCls}>Business Years / Age</label>
                  <input
                    value={form.business_years || ''}
                    onChange={(e) => updateField('business_years', e.target.value)}
                    placeholder="e.g. 4 years"
                    className={inputCls}
                  />
                </div>
                <div>
                  <label className={labelCls}>Legal Document Status</label>
                  <select
                    value={form.legal_doc_status || LEGAL_DOC_STATUSES[0]}
                    onChange={(e) => updateField('legal_doc_status', e.target.value)}
                    className={inputCls}
                  >
                    {LEGAL_DOC_STATUSES.map((o) => (
                      <option key={o} value={o}>{o}</option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className={labelCls}>Monthly Revenue ({form.requested_currency})</label>
                  <input
                    type="number"
                    min="0"
                    step="any"
                    value={form.monthly_revenue ?? ''}
                    onChange={(e) => updateField('monthly_revenue', e.target.value)}
                    className={inputCls}
                  />
                </div>
                <div>
                  <label className={labelCls}>Monthly Operating Expense ({form.requested_currency})</label>
                  <input
                    type="number"
                    min="0"
                    step="any"
                    value={form.monthly_operating_expense ?? ''}
                    onChange={(e) => updateField('monthly_operating_expense', e.target.value)}
                    placeholder="Stock, rent, staff, utilities..."
                    className={inputCls}
                  />
                </div>
                <div>
                  <label className={labelCls}>Existing Debt / Month ({form.requested_currency})</label>
                  <input
                    type="number"
                    min="0"
                    step="any"
                    value={form.existing_debt_monthly ?? ''}
                    onChange={(e) => updateField('existing_debt_monthly', e.target.value)}
                    className={inputCls}
                  />
                </div>
                <div>
                  <label className={labelCls}>CBC Status</label>
                  <select
                    value={form.cbc_status || CBC_STATUSES[0]}
                    onChange={(e) => updateField('cbc_status', e.target.value)}
                    className={inputCls}
                  >
                    {CBC_STATUSES.map((o) => (
                      <option key={o} value={o}>{o}</option>
                    ))}
                  </select>
                </div>
              </div>

              {/* Auto-calculated Net Cash Flow card */}
              <div
                className={`p-4 rounded-xl border flex flex-wrap items-center justify-between gap-3 ${
                  netCashFlow >= 0
                    ? 'bg-emerald-50 border-emerald-200 text-emerald-900'
                    : 'bg-rose-50 border-rose-200 text-rose-900'
                }`}
              >
                <div className="flex items-center gap-3">
                  {netCashFlow >= 0 ? (
                    <TrendingUp className="w-5 h-5 text-emerald-600" />
                  ) : (
                    <AlertTriangle className="w-5 h-5 text-rose-600" />
                  )}
                  <div>
                    <div className="text-[11px] font-bold uppercase tracking-wider opacity-75">
                      Auto-Calculated Net Cash Flow
                    </div>
                    <div className="text-lg font-extrabold">
                      {netCashFlow.toLocaleString()} {form.requested_currency} / month
                    </div>
                  </div>
                </div>
                {installment > 0 && (
                  <div className="px-3 py-1.5 bg-white rounded-lg border border-slate-200 text-xs font-bold">
                    DSCR Coverage: <span className={dscr >= 1.25 ? 'text-emerald-600' : 'text-amber-600'}>{dscr.toFixed(2)}x</span>
                  </div>
                )}
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <div>
                  <label className={labelCls}>Proposed Tenor (Months)</label>
                  <input
                    type="number"
                    min="1"
                    value={form.proposed_tenor_months ?? 24}
                    onChange={(e) => updateField('proposed_tenor_months', e.target.value)}
                    className={inputCls}
                  />
                </div>
                <div>
                  <div className="flex items-center justify-between mb-1">
                    <label className="text-xs font-bold text-slate-600">
                      Estimated Installment ({form.requested_currency}/mo)
                    </label>
                    <button
                      type="button"
                      onClick={() =>
                        updateField(
                          'estimated_installment',
                          estimateMonthlyInstallment(form.requested_amount, form.proposed_tenor_months)
                        )
                      }
                      className="text-[11px] font-bold text-indigo-600 hover:underline"
                    >
                      Auto-Estimate
                    </button>
                  </div>
                  <input
                    type="number"
                    min="0"
                    step="any"
                    value={form.estimated_installment ?? ''}
                    onChange={(e) => updateField('estimated_installment', e.target.value)}
                    className={inputCls}
                  />
                </div>
              </div>
            </div>
          )}

          {activeSection === 'collateral' && (
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className={labelCls}>Collateral Type</label>
                <select
                  value={form.collateral_type || COLLATERAL_TYPES[0]}
                  onChange={(e) => updateField('collateral_type', e.target.value)}
                  className={inputCls}
                >
                  {COLLATERAL_TYPES.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className={labelCls}>Collateral Owner</label>
                <input
                  value={form.collateral_owner || ''}
                  onChange={(e) => updateField('collateral_owner', e.target.value)}
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Collateral Location</label>
                <input
                  value={form.collateral_location || ''}
                  onChange={(e) => updateField('collateral_location', e.target.value)}
                  className={inputCls}
                />
              </div>
              <div>
                <div className="flex items-center justify-between mb-1">
                  <label className="text-xs font-bold text-slate-600">
                    Est. Collateral Value ({form.requested_currency})
                  </label>
                  {ltv > 0 && (
                    <span
                      className={`text-[11px] font-bold px-2 py-0.5 rounded-full ${
                        ltv <= 70 ? 'bg-emerald-50 text-emerald-700' : 'bg-amber-50 text-amber-700'
                      }`}
                    >
                      LTV {ltv.toFixed(0)}%
                    </span>
                  )}
                </div>
                <input
                  type="number"
                  min="0"
                  step="any"
                  value={form.estimated_collateral_value ?? ''}
                  onChange={(e) => updateField('estimated_collateral_value', e.target.value)}
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Last Site Visit Date</label>
                <input
                  type="date"
                  value={form.site_visit_date || ''}
                  onChange={(e) => updateField('site_visit_date', e.target.value)}
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Land Office Registration Status</label>
                <select
                  value={form.land_office_status || LAND_OFFICE_STATUSES[0]}
                  onChange={(e) => updateField('land_office_status', e.target.value)}
                  className={inputCls}
                >
                  {LAND_OFFICE_STATUSES.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
              <div className="sm:col-span-2">
                <label className={labelCls}>Site Visit Findings</label>
                <textarea
                  rows={3}
                  value={form.site_visit_findings || ''}
                  onChange={(e) => updateField('site_visit_findings', e.target.value)}
                  placeholder="Inventory observed, customer traffic, property access & condition..."
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Disbursement Date</label>
                <input
                  type="date"
                  value={form.disbursement_date || ''}
                  onChange={(e) => updateField('disbursement_date', e.target.value)}
                  className={inputCls}
                />
              </div>
              <div>
                <label className={labelCls}>Post-Disbursement Repayment Health</label>
                <select
                  value={form.repayment_health || REPAYMENT_HEALTH_OPTIONS[0]}
                  onChange={(e) => updateField('repayment_health', e.target.value)}
                  className={inputCls}
                >
                  {REPAYMENT_HEALTH_OPTIONS.map((o) => (
                    <option key={o} value={o}>{o}</option>
                  ))}
                </select>
              </div>
            </div>
          )}

          </div>

          {/* Pinned Footer Buttons */}
          <div className="px-6 py-4 border-t border-slate-100 bg-white shrink-0 flex items-center justify-between gap-3">
            {initialLead && onDelete ? (
              <button
                type="button"
                onClick={() => {
                  if (window.confirm(`Delete lead ${initialLead.lead_code}?`)) {
                    onDelete(initialLead.id);
                    onClose();
                  }
                }}
                className="flex items-center gap-1.5 px-3 py-2 text-xs font-bold text-rose-600 hover:bg-rose-50 rounded-xl"
              >
                <Trash2 className="w-4 h-4" />
                Delete
              </button>
            ) : (
              <div />
            )}
            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={onClose}
                className="px-4 py-2 text-xs font-bold text-slate-600 hover:bg-slate-100 rounded-xl"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="flex items-center gap-1.5 px-5 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white text-xs font-bold rounded-xl shadow-xs"
              >
                <Save className="w-4 h-4" />
                {initialLead ? 'Save Changes' : 'Save Lead'}
              </button>
            </div>
          </div>
        </form>
      </div>
    </div>
  );
}
