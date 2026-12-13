import React from 'react';

export function PriorityBadge({ priority }) {
  const styles = {
    LOW: 'bg-slate-100 text-slate-700 border-slate-200',
    MEDIUM: 'bg-blue-50 text-blue-700 border-blue-200',
    HIGH: 'bg-amber-50 text-amber-700 border-amber-200',
    URGENT: 'bg-rose-50 text-rose-700 border-rose-200 animate-pulse',
  };

  const labels = {
    LOW: 'Low',
    MEDIUM: 'Medium',
    HIGH: 'High',
    URGENT: 'Urgent',
  };

  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-semibold border ${
        styles[priority] || styles.MEDIUM
      }`}
    >
      {labels[priority] || priority}
    </span>
  );
}

export function CategoryBadge({ category }) {
  const categoryStyles = {
    Study: 'bg-indigo-50 text-indigo-700 border-indigo-200',
    Work: 'bg-sky-50 text-sky-700 border-sky-200',
    Health: 'bg-emerald-50 text-emerald-700 border-emerald-200',
    Personal: 'bg-amber-50 text-amber-700 border-amber-200',
    Coding: 'bg-purple-50 text-purple-700 border-purple-200',
  };

  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded-md text-xs font-medium border ${
        categoryStyles[category] || 'bg-slate-50 text-slate-600 border-slate-200'
      }`}
    >
      {category}
    </span>
  );
}
