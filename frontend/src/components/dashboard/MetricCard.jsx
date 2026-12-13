import React from 'react';
import { CheckCircle2, Clock, AlertTriangle, Layers } from 'lucide-react';

export function MetricCards({ total, completed, pending, overdue }) {
  const cards = [
    {
      id: 'total',
      label: 'Total Tasks',
      value: total,
      subtext: 'Scheduled today',
      icon: Layers,
      color: 'text-indigo-600',
      bg: 'bg-indigo-50',
      border: 'border-slate-200',
    },
    {
      id: 'completed',
      label: 'Completed',
      value: completed,
      subtext: `${total > 0 ? Math.round((completed / total) * 100) : 0}% success rate`,
      icon: CheckCircle2,
      color: 'text-emerald-600',
      bg: 'bg-emerald-50',
      border: 'border-slate-200',
    },
    {
      id: 'pending',
      label: 'Pending',
      value: pending,
      subtext: 'To be done today',
      icon: Clock,
      color: 'text-amber-600',
      bg: 'bg-amber-50',
      border: 'border-slate-200',
    },
    {
      id: 'overdue',
      label: 'Overdue',
      value: overdue,
      subtext: overdue > 0 ? 'Requires attention' : 'All up to date',
      icon: AlertTriangle,
      color: overdue > 0 ? 'text-rose-600' : 'text-slate-400',
      bg: overdue > 0 ? 'bg-rose-50' : 'bg-slate-50',
      border: overdue > 0 ? 'border-rose-200' : 'border-slate-200',
    },
  ];

  return (
    <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4">
      {cards.map((card) => {
        const Icon = card.icon;
        return (
          <div
            key={card.id}
            className={`bg-white rounded-xl p-4 sm:p-5 border ${card.border} shadow-xs hover:shadow-sm transition-shadow`}
          >
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider">
                {card.label}
              </span>
              <div className={`p-2 rounded-lg ${card.bg} ${card.color}`}>
                <Icon className="w-4 h-4" />
              </div>
            </div>
            <div className="flex items-baseline gap-2">
              <span className="text-2xl sm:text-3xl font-bold text-slate-900 tracking-tight">
                {card.value}
              </span>
            </div>
            <p className="text-xs text-slate-500 mt-1">{card.subtext}</p>
          </div>
        );
      })}
    </div>
  );
}
