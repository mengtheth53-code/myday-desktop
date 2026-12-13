import React from 'react';

export function ProgressBar({ percentage, color = 'bg-indigo-600', height = 'h-2' }) {
  const safePercentage = Math.min(100, Math.max(0, Math.round(percentage || 0)));

  return (
    <div className={`w-full bg-slate-100 rounded-full overflow-hidden ${height}`}>
      <div
        className={`${color} ${height} rounded-full transition-all duration-500 ease-out`}
        style={{ width: `${safePercentage}%` }}
      />
    </div>
  );
}
