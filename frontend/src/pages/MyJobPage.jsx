import React, { useState, useMemo } from 'react';
import {
  Briefcase,
  Plus,
  Search,
  Download,
  Phone,
  Edit3,
  Sparkles,
  CalendarClock,
  DollarSign,
  CheckCircle2,
  Users,
} from 'lucide-react';
import {
  PIPELINE_STAGES,
  jobLeadService,
} from '../services/jobLeadService';
import { JobLeadModal } from '../components/job/JobLeadModal';

const STAGE_STYLES = {
  'New Lead': 'bg-sky-50 text-sky-700 border-sky-200',
  'Site Visit Scheduled': 'bg-amber-50 text-amber-700 border-amber-200',
  'Docs & CBC Check': 'bg-indigo-50 text-indigo-700 border-indigo-200',
  'Credit Review': 'bg-violet-50 text-violet-700 border-violet-200',
  'Collateral & Disbursement': 'bg-purple-50 text-purple-700 border-purple-200',
  'Active & Monitoring': 'bg-emerald-50 text-emerald-700 border-emerald-200',
  'Closed - Won': 'bg-emerald-100 text-emerald-800 border-emerald-300',
  'Closed - Lost': 'bg-rose-50 text-rose-700 border-rose-200',
};

export function MyJobPage({ leads, onCreateLead, onUpdateLead, onDeleteLead, onCreateSample }) {
  const [search, setSearch] = useState('');
  const [stageFilter, setStageFilter] = useState('ALL');
  const [followUpFilter, setFollowUpFilter] = useState('ALL'); // ALL | TODAY | OVERDUE | UPCOMING | DATE
  const [specificDate, setSpecificDate] = useState('');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingLead, setEditingLead] = useState(null);

  const todayStr = new Date().toISOString().split('T')[0];

  const stats = useMemo(() => {
    const todayCount = leads.filter((l) => l.next_follow_up_date === todayStr).length;
    const overdueCount = leads.filter(
      (l) =>
        l.next_follow_up_date &&
        l.next_follow_up_date < todayStr &&
        l.pipeline_stage !== 'Closed - Won' &&
        l.pipeline_stage !== 'Closed - Lost'
    ).length;
    const usdVolume = leads
      .filter((l) => l.requested_currency === 'USD' && l.pipeline_stage !== 'Closed - Lost')
      .reduce((acc, l) => acc + (Number(l.requested_amount) || 0), 0);
    const activeWon = leads.filter(
      (l) => l.pipeline_stage === 'Active & Monitoring' || l.pipeline_stage === 'Closed - Won'
    ).length;
    return { todayCount, overdueCount, usdVolume, activeWon };
  }, [leads, todayStr]);

  const filteredLeads = useMemo(() => {
    const weekLater = new Date();
    weekLater.setDate(weekLater.getDate() + 7);
    const weekLaterStr = weekLater.toISOString().split('T')[0];

    return leads.filter((lead) => {
      if (stageFilter !== 'ALL' && lead.pipeline_stage !== stageFilter) return false;

      if (followUpFilter === 'TODAY' && lead.next_follow_up_date !== todayStr) return false;
      if (
        followUpFilter === 'OVERDUE' &&
        !(
          lead.next_follow_up_date &&
          lead.next_follow_up_date < todayStr &&
          lead.pipeline_stage !== 'Closed - Won' &&
          lead.pipeline_stage !== 'Closed - Lost'
        )
      ) {
        return false;
      }
      if (
        followUpFilter === 'UPCOMING' &&
        !(lead.next_follow_up_date && lead.next_follow_up_date >= todayStr && lead.next_follow_up_date <= weekLaterStr)
      ) {
        return false;
      }
      if (followUpFilter === 'DATE' && specificDate && lead.next_follow_up_date !== specificDate) {
        return false;
      }

      if (search.trim()) {
        const q = search.toLowerCase();
        const hay = [
          lead.lead_code,
          lead.client_name,
          lead.business_name,
          lead.phone_number,
          lead.location_area,
        ]
          .filter(Boolean)
          .join(' ')
          .toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [leads, stageFilter, followUpFilter, specificDate, search, todayStr]);

  const handleExportCsv = () => {
    const cols = [
      'lead_code',
      'client_name',
      'phone_number',
      'client_type',
      'business_name',
      'business_type',
      'location_area',
      'requested_amount',
      'requested_currency',
      'loan_purpose',
      'pipeline_stage',
      'next_follow_up_date',
      'quick_note',
      'business_years',
      'legal_doc_status',
      'monthly_revenue',
      'monthly_operating_expense',
      'existing_debt_monthly',
      'net_cash_flow',
      'cbc_status',
      'proposed_tenor_months',
      'estimated_installment',
      'collateral_type',
      'collateral_owner',
      'collateral_location',
      'estimated_collateral_value',
      'site_visit_date',
      'site_visit_findings',
      'land_office_status',
      'disbursement_date',
      'repayment_health',
    ];
    const esc = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
    const csv = [cols.join(','), ...leads.map((l) => cols.map((c) => esc(l[c])).join(','))].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `aba_sbl_pipeline_${todayStr}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div className="space-y-6 pb-10">
      {/* Header Banner */}
      <div className="bg-gradient-to-r from-[#005B82] to-[#0A2E4D] rounded-2xl p-6 text-white shadow-xs flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="p-3 bg-white/15 rounded-2xl">
            <Briefcase className="w-7 h-7 text-white" />
          </div>
          <div>
            <h1 className="text-xl sm:text-2xl font-extrabold tracking-tight">
              My Job • ABA Small Business Loan Pipeline
            </h1>
            <p className="text-xs sm:text-sm text-sky-100 mt-0.5">
              Track client leads, site visits, net cash flow, CBC status, land office &amp; post-disbursement health.
            </p>
          </div>
        </div>
        <div className="flex items-center gap-2 shrink-0">
          {leads.length > 0 && (
            <button
              type="button"
              onClick={handleExportCsv}
              className="flex items-center gap-1.5 px-3.5 py-2 bg-white/10 hover:bg-white/20 text-white rounded-xl text-xs font-bold border border-white/20"
            >
              <Download className="w-4 h-4" />
              Export CSV
            </button>
          )}
          <button
            type="button"
            onClick={() => {
              setEditingLead(null);
              setIsModalOpen(true);
            }}
            className="flex items-center gap-1.5 px-4 py-2.5 bg-white text-[#0A2E4D] hover:bg-sky-50 rounded-xl text-xs font-extrabold shadow-xs"
          >
            <Plus className="w-4 h-4" />
            New Lead
          </button>
        </div>
      </div>

      {/* KPI Strip */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="bg-white p-4 rounded-2xl border border-slate-200 flex items-center gap-3">
          <div className="p-2.5 rounded-xl bg-indigo-50 text-indigo-600"><Users className="w-5 h-5" /></div>
          <div>
            <div className="text-xl font-extrabold text-slate-900">{leads.length}</div>
            <div className="text-xs text-slate-500 font-medium">Total Pipeline Leads</div>
          </div>
        </div>
        <div className="bg-white p-4 rounded-2xl border border-slate-200 flex items-center gap-3">
          <div className="p-2.5 rounded-xl bg-amber-50 text-amber-600"><CalendarClock className="w-5 h-5" /></div>
          <div>
            <div className="text-xl font-extrabold text-slate-900">{stats.todayCount + stats.overdueCount}</div>
            <div className="text-xs text-slate-500 font-medium">
              Follow-ups ({stats.overdueCount} overdue)
            </div>
          </div>
        </div>
        <div className="bg-white p-4 rounded-2xl border border-slate-200 flex items-center gap-3">
          <div className="p-2.5 rounded-xl bg-sky-50 text-sky-600"><DollarSign className="w-5 h-5" /></div>
          <div>
            <div className="text-xl font-extrabold text-slate-900">${stats.usdVolume.toLocaleString()}</div>
            <div className="text-xs text-slate-500 font-medium">Active Volume (USD)</div>
          </div>
        </div>
        <div className="bg-white p-4 rounded-2xl border border-slate-200 flex items-center gap-3">
          <div className="p-2.5 rounded-xl bg-emerald-50 text-emerald-600"><CheckCircle2 className="w-5 h-5" /></div>
          <div>
            <div className="text-xl font-extrabold text-slate-900">{stats.activeWon}</div>
            <div className="text-xs text-slate-500 font-medium">Active / Disbursed</div>
          </div>
        </div>
      </div>

      {/* Morning Filters */}
      <div className="bg-white p-4 rounded-2xl border border-slate-200 space-y-3">
        <div className="flex flex-wrap items-center gap-3">
          <div className="relative flex-1 min-w-[220px]">
            <Search className="w-4 h-4 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search SBL code, client, business, phone, area..."
              className="w-full pl-9 pr-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500"
            />
          </div>
          <select
            value={stageFilter}
            onChange={(e) => setStageFilter(e.target.value)}
            className="px-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm font-medium text-slate-700"
          >
            <option value="ALL">All Pipeline Stages</option>
            {PIPELINE_STAGES.map((s) => (
              <option key={s} value={s}>{s}</option>
            ))}
          </select>
          <input
            type="date"
            value={specificDate}
            onChange={(e) => {
              setSpecificDate(e.target.value);
              setFollowUpFilter(e.target.value ? 'DATE' : 'ALL');
            }}
            className="px-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-700"
            title="Filter by exact follow-up date"
          />
        </div>

        <div className="flex flex-wrap gap-2">
          {[
            ['ALL', 'All Follow-ups'],
            ['TODAY', `Today (${stats.todayCount})`],
            ['OVERDUE', `Overdue (${stats.overdueCount})`],
            ['UPCOMING', 'Next 7 Days'],
          ].map(([key, label]) => (
            <button
              key={key}
              type="button"
              onClick={() => {
                setSpecificDate('');
                setFollowUpFilter(key);
              }}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-colors ${
                followUpFilter === key
                  ? 'bg-indigo-600 text-white'
                  : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
              }`}
            >
              {label}
            </button>
          ))}
        </div>
      </div>

      {/* Main 6–8 Column Table or Friendly Empty State */}
      {filteredLeads.length === 0 ? (
        <div className="bg-white rounded-2xl border border-slate-200 p-10 text-center space-y-4">
          <div className="w-14 h-14 rounded-2xl bg-indigo-50 text-indigo-600 flex items-center justify-center mx-auto">
            <Briefcase className="w-7 h-7" />
          </div>
          <div>
            <h3 className="text-lg font-bold text-slate-900">
              {leads.length === 0 ? 'Start Your ABA Small Business Pipeline' : 'No Leads Match Current Filter'}
            </h3>
            <p className="text-sm text-slate-500 max-w-md mx-auto mt-1">
              {leads.length === 0
                ? 'Capture core client & business details in seconds, then expand Financial/CBC and Collateral tabs during site visits.'
                : 'Reset filters or adjust your search query to view your saved leads.'}
            </p>
          </div>
          <div className="flex flex-wrap justify-center gap-3">
            <button
              type="button"
              onClick={() => {
                setEditingLead(null);
                setIsModalOpen(true);
              }}
              className="inline-flex items-center gap-1.5 px-4 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white rounded-xl text-xs font-bold"
            >
              <Plus className="w-4 h-4" />
              Add Your First Lead
            </button>
            {leads.length === 0 && (
              <button
                type="button"
                onClick={onCreateSample}
                className="inline-flex items-center gap-1.5 px-4 py-2.5 bg-slate-100 hover:bg-slate-200 text-slate-700 rounded-xl text-xs font-bold"
              >
                <Sparkles className="w-4 h-4 text-amber-500" />
                Load Sample (SBL-001)
              </button>
            )}
          </div>
        </div>
      ) : (
        <div className="bg-white rounded-2xl border border-slate-200 overflow-hidden shadow-xs">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-slate-50 border-b border-slate-200 text-[11px] font-bold uppercase tracking-wider text-slate-500">
                  <th className="py-3.5 px-4">Code</th>
                  <th className="py-3.5 px-4">Client / Business</th>
                  <th className="py-3.5 px-4">Phone</th>
                  <th className="py-3.5 px-4">Amount</th>
                  <th className="py-3.5 px-4">Purpose</th>
                  <th className="py-3.5 px-4">Stage</th>
                  <th className="py-3.5 px-4">Next Follow-up</th>
                  <th className="py-3.5 px-4 text-right">Details</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 text-sm">
                {filteredLeads.map((lead) => {
                  const isOverdue =
                    lead.next_follow_up_date &&
                    lead.next_follow_up_date < todayStr &&
                    lead.pipeline_stage !== 'Closed - Won' &&
                    lead.pipeline_stage !== 'Closed - Lost';
                  const isToday = lead.next_follow_up_date === todayStr;

                  return (
                    <tr
                      key={lead.id}
                      onClick={() => {
                        setEditingLead(lead);
                        setIsModalOpen(true);
                      }}
                      className="hover:bg-slate-50/80 cursor-pointer transition-colors"
                    >
                      <td className="py-3.5 px-4 whitespace-nowrap">
                        <span className="inline-block px-2 py-1 bg-indigo-50 text-indigo-700 font-extrabold text-xs rounded-md whitespace-nowrap">
                          {lead.lead_code}
                        </span>
                      </td>
                      <td className="py-3.5 px-4">
                        <div className="font-bold text-slate-900">{lead.client_name}</div>
                        <div className="text-xs text-slate-500">
                          {lead.business_name} • {lead.business_type}
                        </div>
                      </td>
                      <td className="py-3.5 px-4 text-slate-700 whitespace-nowrap">
                        <span className="inline-flex items-center gap-1">
                          <Phone className="w-3.5 h-3.5 text-slate-400" />
                          {lead.phone_number}
                        </span>
                      </td>
                      <td className="py-3.5 px-4 font-bold text-slate-900 whitespace-nowrap">
                        {Number(lead.requested_amount) > 0
                          ? `${Number(lead.requested_amount).toLocaleString()} ${lead.requested_currency}`
                          : '-'}
                      </td>
                      <td className="py-3.5 px-4 text-xs text-slate-600">{lead.loan_purpose}</td>
                      <td
                        className="py-3.5 px-4"
                        onClick={(e) => e.stopPropagation()}
                      >
                        <select
                          value={lead.pipeline_stage}
                          onChange={(e) =>
                            onUpdateLead(lead.id, { ...lead, pipeline_stage: e.target.value })
                          }
                          className={`text-xs font-bold px-2.5 py-1 rounded-full border ${
                            STAGE_STYLES[lead.pipeline_stage] || 'bg-slate-100 text-slate-700 border-slate-200'
                          }`}
                        >
                          {PIPELINE_STAGES.map((s) => (
                            <option key={s} value={s}>{s}</option>
                          ))}
                        </select>
                      </td>
                      <td className="py-3.5 px-4 whitespace-nowrap text-xs">
                        <span
                          className={
                            isOverdue
                              ? 'font-extrabold text-rose-600'
                              : isToday
                              ? 'font-extrabold text-amber-600'
                              : 'text-slate-600 font-medium'
                          }
                        >
                          {lead.next_follow_up_date || '-'}
                          {isOverdue ? ' (Overdue)' : isToday ? ' (Today)' : ''}
                        </span>
                      </td>
                      <td className="py-3.5 px-4 text-right">
                        <button
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            setEditingLead(lead);
                            setIsModalOpen(true);
                          }}
                          className="p-1.5 text-indigo-600 hover:bg-indigo-50 rounded-lg"
                          title="View / Edit 3-Section Details"
                        >
                          <Edit3 className="w-4 h-4" />
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      )}

      <JobLeadModal
        isOpen={isModalOpen}
        initialLead={editingLead}
        suggestedLeadCode={jobLeadService.generateNextLeadCode(leads)}
        onClose={() => {
          setIsModalOpen(false);
          setEditingLead(null);
        }}
        onSave={(payload) => {
          if (editingLead) {
            onUpdateLead(editingLead.id, payload);
          } else {
            onCreateLead(payload);
          }
        }}
        onDelete={onDeleteLead}
      />
    </div>
  );
}
