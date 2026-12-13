import React, { useState } from 'react';
import { BarChart2 } from 'lucide-react';

export function WeeklyOverview({ weeklyStats = [] }) {
  const [hoveredIndex, setHoveredIndex] = useState(null);

  // Compute total completion stats
  const totalCompleted = weeklyStats.reduce((sum, item) => sum + (item.completed || 0), 0);
  const totalPlanned = weeklyStats.reduce((sum, item) => sum + (item.total || 0), 0);
  const avgPct = totalPlanned > 0 ? Math.round((totalCompleted / totalPlanned) * 100) : 0;

  // Active day to highlight in header
  const activeItem =
    hoveredIndex !== null
      ? weeklyStats[hoveredIndex]
      : weeklyStats.find((d) => d.isToday) || weeklyStats[weeklyStats.length - 1];

  return (
    <div className="bg-white rounded-2xl border border-slate-200 p-5 sm:p-6 shadow-xs space-y-4">
      {/* Header */}
      <div className="flex items-center justify-between pb-3 border-b border-slate-100">
        <div>
          <h3 className="text-base font-bold text-slate-900 tracking-tight flex items-center gap-2">
            <BarChart2 className="w-4 h-4 text-indigo-600" />
            <span>Weekly Momentum</span>
          </h3>
          <p className="text-xs text-slate-500">
            Last 7 days task execution trends
          </p>
        </div>

        {/* Dynamic Detail Pill */}
        <div className="text-right">
          <span className="text-[11px] font-bold text-indigo-700 bg-indigo-50 border border-indigo-100 px-2.5 py-1 rounded-lg">
            {activeItem
              ? `${activeItem.day}: ${activeItem.completed}/${activeItem.total} (${activeItem.pct}%)`
              : `${avgPct}% avg`}
          </span>
        </div>
      </div>

      {/* 7-Day Completion Bar Chart (matching Image 1) */}
      <div className="pt-3 flex items-end justify-between gap-2 sm:gap-3 h-36 border-b border-slate-100 pb-2">
        {weeklyStats.map((item, idx) => {
          const isHovered = hoveredIndex === idx;
          const heightPercent = Math.min(100, Math.max(10, item.pct || Math.round(((item.completed || 0) / (item.total || 1)) * 100)));

          return (
            <div
              key={item.day || idx}
              className="flex-1 flex flex-col items-center h-full justify-end cursor-pointer group relative"
              onMouseEnter={() => setHoveredIndex(idx)}
              onMouseLeave={() => setHoveredIndex(null)}
              onClick={() => setHoveredIndex(idx)}
            >
              {/* Floating Tooltip */}
              <div
                className={`absolute -top-8 z-10 px-2 py-0.5 bg-slate-900 text-white text-[10px] font-semibold rounded-md shadow-md whitespace-nowrap pointer-events-none transition-all duration-150 ${
                  isHovered ? 'opacity-100 -translate-y-1' : 'opacity-0 translate-y-0'
                }`}
              >
                {item.day}: {item.completed}/{item.total} ({item.pct}%)
              </div>

              {/* Bar Capsule: Light track (planned capacity) + Solid fill (completed tasks) */}
              <div
                className={`w-full max-w-[32px] sm:max-w-[38px] bg-indigo-100 group-hover:bg-indigo-200/90 rounded-t-lg relative transition-all overflow-hidden h-full flex items-end ${
                  item.isToday ? 'ring-2 ring-indigo-500 ring-offset-1' : ''
                }`}
              >
                <div
                  className="w-full bg-indigo-600 rounded-t-lg transition-all duration-500 group-hover:bg-indigo-700"
                  style={{ height: `${heightPercent}%` }}
                />
              </div>

              {/* Clean Day Label */}
              <span
                className={`text-xs font-semibold mt-2 transition-colors ${
                  item.isToday
                    ? 'text-indigo-700 font-bold'
                    : isHovered
                    ? 'text-slate-900 font-bold'
                    : 'text-slate-500'
                }`}
              >
                {item.day}
              </span>
            </div>
          );
        })}
      </div>

      {/* Legend (matching Image 1) */}
      <div className="flex items-center justify-between text-xs text-slate-500 pt-1">
        <div className="flex items-center gap-2">
          <span className="w-2.5 h-2.5 bg-indigo-600 rounded-full inline-block" />
          <span className="text-[11px] font-medium text-slate-600">Completed tasks</span>
        </div>
        <div className="flex items-center gap-2">
          <span className="w-2.5 h-2.5 bg-indigo-100 rounded-full inline-block" />
          <span className="text-[11px] font-medium text-slate-400">Planned capacity</span>
        </div>
      </div>
    </div>
  );
}
